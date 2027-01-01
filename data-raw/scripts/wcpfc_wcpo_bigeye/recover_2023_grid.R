# From the SAIO root, source this file and call bet_2023_grid() for the
# additional outputs. No model is run and no working table is written.
bet_2023_id <- "wcpfc_wcpo_bigeye_2023"
bet_2023_revision <- "9a1f2752f8a0b3102401cfca951d0cad78878fb1"
bet_2023_repo <- "https://github.com/PacificCommunity/ofp-sam-bet-2023-grid"
bet_2023_url <- paste0(bet_2023_repo, "/tree/", bet_2023_revision)

bet_2023_sources <- function(root = ".", cache = file.path(root, "source_cache"),
                             reports = cache) {
  m <- read.csv(file.path(root, "data-raw", "provenance", bet_2023_id, "sources.csv"),
                colClasses = "character", check.names = FALSE)
  grid <- m$revision == bet_2023_revision
  stopifnot(nrow(m) == 6L, sum(grid) == 4L, !anyDuplicated(m$file),
            all(grepl(bet_2023_revision, m$url[grid], fixed = TRUE)))
  m$path <- file.path(ifelse(grid, cache, reports), m$file)
  sha256 <- function(path) {
    bytes <- readBin(path, "raw", n = file.size(path))
    digest::digest(bytes, algo = "sha256", serialize = FALSE)
  }
  stopifnot(all(file.exists(m$path)), all(file.size(m$path) == as.numeric(m$bytes)),
            all(vapply(m$path, sha256, character(1L)) == m$sha256))
  rownames(m) <- basename(m$file)
  m
}

bet_2023_grid <- function(sources = bet_2023_sources()) {
  read_grid <- function(file) read.csv(sources[file, "path"], check.names = FALSE)
  annual <- read_grid("median_sb_time_series.csv")
  estimates <- read_grid("estimation_uncertainty.csv")
  fields <- c("Mean", "Median", "Min", "10%ile", "90%ile", "Max")
  labels <- c("mean", "median", "minimum", "10th percentile", "90th percentile", "maximum")
  stopifnot(identical(names(annual), c("Year", "SB")),
            identical(annual$Year, 1952:2021), all(is.finite(annual$SB) & annual$SB > 0),
            identical(names(estimates), c("Refpt", fields)),
            identical(estimates$Refpt, c("depletion", "ffmsy", "sbsbmsy")),
            all(is.finite(as.matrix(estimates[fields]))))
  make <- function(type, measure, year, value, unit, file, notes, scenario) {
    data.frame(assessment_id = bet_2023_id, type, measure,
      fleet = NA_character_, survey = NA_character_, sex = NA_character_,
      region = NA_character_, season = NA_character_, year, age = NA_real_,
      age_group = NA_character_, value, se = NA_real_, lwr = NA_real_, upr = NA_real_,
      unit, source_type = "native_model", source_reference = sources[file, "url"],
      notes, scenario, stringsAsFactors = FALSE)
  }
  series <- make("biomass", "spawning_potential_biomass", annual$Year,
    annual$SB, "metric tonnes", "median_sb_time_series.csv",
    paste("All regions. Median annual spawning potential across 54 structural models.",
          "Figure 64 shows thousands of tonnes. The CSV reports tonnes. No annual limits supplied."),
    "54-model grid median")
  definitions <- c(
    paste("SB recent / SB F=0. Mean spawning potential in 2018-2021 relative to the unfished",
          "average. Methods give 2012-2021 for the denominator and Table 4 gives 2011-2020."),
    "F recent / FMSY. Average fishing mortality over 2017-2020 relative to fishing mortality at MSY.",
    "SB recent / SBMSY. Mean spawning potential over 2018-2021 relative to spawning potential at MSY.")
  periods <- c("2018-2021", "2017-2020", "2018-2021")
  measures <- c("spawning_output_ratio_to_unfished", "F_ratio_to_Fmsy", "SSB_ratio_to_SSBMSY")
  type <- c("biomass", "mortality", "biomass")
  summaries <- lapply(seq_len(nrow(estimates)), function(i) {
    values <- unname(unlist(estimates[i, fields]))
    stopifnot(all(diff(values[c(3, 4, 2, 5, 6)]) >= 0))
    make(type[i], measures[i], NA_integer_, values, "ratio", "estimation_uncertainty.csv",
         paste(definitions[i], "Table 5 includes structural and estimation uncertainty.",
               "Percentiles are distribution summaries."),
         paste("54-model grid plus estimation uncertainty", periods[i], labels))
  })
  out <- do.call(rbind, c(list(series), summaries))
  stopifnot(nrow(out) == 88L, !anyDuplicated(out[c("measure", "year", "scenario")]))
  out
}

# Return only the metadata rows to replace, preserving identifiers and screening fields.
bet_2023_metadata <- function(assessments, assumptions, candidates) {
  a <- subset(assessments, assessment_id == bet_2023_id)
  h <- subset(assumptions, assessment_id == bet_2023_id & setting == "advice_basis")
  k <- subset(candidates, candidate_id == "NOAA:11684")
  stopifnot(nrow(a) == 1L, nrow(h) == 1L, nrow(k) == 1L,
    a$stock_id == "wcpfc_wcpo_bigeye", k$matched_stock_id == a$stock_id,
    a$terminal_year == 2021L, a$model_version == "2023 diagnostic reference fit")
  a$notes <- paste("The accepted 2023 assessment through 2021 uses a 54-model advice grid.",
    "Age-specific estimates are from the diagnostic fit. Labelled grid scenarios give annual",
    "median spawning potential and three reference distributions with estimation uncertainty.",
    "SC22 reached no consensus on the 2026 uncertainty grid.")
  h$value <- paste("Unweighted 54-model advice grid. Diagnostic fit retained separately.",
    "Grid axes are tag mixing (1 or 2 quarters), size divisor (10, 20, 40),",
    "age weight (0.5, 0.75, 1) and steepness (0.65, 0.8, 0.95).")
  h$source_reference <- paste("WCPFC-SC19-2023/SA-WP-05 Rev. 02, Table 5 and", bet_2023_url)
  h$notes <- paste("Each model contributes 1000 simulations for the three recent ratios.",
    "Annual spawning potential is a median across the structural grid alone.")
  k$output_evidence <- paste("The diagnostic reference fit supplies recruitment, biomass,",
    "N, F, M, predicted catch and CPUE through 2021. Separate grid outputs give",
    "70 annual spawning potential medians and 18 distribution statistics for three ratios.")
  k$notes <- paste("The WCPO unit is distinct from Atlantic and eastern Pacific bigeye.",
    "See data-raw/source_reviews/wcpfc_wcpo_bigeye.md for the 2023 assessment,",
    "the diagnostic fit, the grid summaries and the later SC22 decision.")
  if (!grepl(bet_2023_url, k$detailed_source_url, fixed = TRUE))
    k$detailed_source_url <- paste(k$detailed_source_url, bet_2023_url, sep = "; ")
  list(assessments = a, assumptions = h, candidates = k)
}

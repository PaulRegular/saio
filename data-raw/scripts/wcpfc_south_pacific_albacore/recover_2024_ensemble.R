# Supplemental 2024 South Pacific albacore outputs. Source this file at the
# SAIO root and call alb_2024_ensemble(). No model or external script is run.
alb_2024_id <- "wcpfc_south_pacific_albacore_2024"
alb_2024_stock <- "wcpfc_south_pacific_albacore"
alb_2024_revision <- "721a244040fd4e3c8a96af7934941d438c6761c3"
alb_2024_url <- paste0("https://github.com/PacificCommunity/ofp-sam-alb-2024-ensemble/tree/",
                       alb_2024_revision)
alb_2024_report <- "south_pacific_albacore_assessment_2024_rev3.pdf"

alb_2024_sources <- function(root = ".", cache = file.path(root, "source_cache"),
                             reports = cache) {
  src <- read.csv(file.path(root, "data-raw", "provenance", alb_2024_id, "sources.csv"),
                  colClasses = "character", check.names = FALSE)
  m <- src[src$file == alb_2024_report | startsWith(src$file, "ensemble/"), ]
  is_spc <- startsWith(m$file, "ensemble/")
  stopifnot(nrow(m) == 4L, !anyDuplicated(m$file), sum(is_spc) == 3L,
            all(m$revision[is_spc] == alb_2024_revision),
            all(grepl(alb_2024_revision, m$url[is_spc], fixed = TRUE)))
  m$path <- file.path(ifelse(is_spc, cache, reports), alb_2024_stock, alb_2024_id, m$file)
  hash <- function(path) digest::digest(readBin(path, "raw", n = file.size(path)),
                                      algo = "sha256", serialize = FALSE)
  stopifnot(all(file.exists(m$path)),
            all(file.size(m$path[is_spc]) == as.numeric(m$bytes[is_spc])),
            all(vapply(m$path, hash, character(1L)) == tolower(m$sha256)))
  rownames(m) <- basename(m$file)
  m
}

alb_2024_ensemble <- function(sources = alb_2024_sources()) {
  doc <- pdftools::pdf_text(sources[alb_2024_report, "path"])
  page <- grep("Table 9: Summary of reference points over the model ensemble", doc,
               fixed = TRUE)
  stopifnot(identical(page, 64L))
  lines <- trimws(strsplit(doc[page], "\n", fixed = TRUE)[[1L]])
  region <- which(lines == "WCPFC-CA only")
  combined <- which(lines == "Including estimation uncertainty")
  stopifnot(length(region) == 1L, length(combined) == 1L, region < combined,
            any(grepl("^Mean +Median +Min +10% +90% +Max$", lines)))
  # Skip the region-only block altogether. Require exactly three matching rows
  # in each full-area section, with no iTRP-normalised rows.
  extract <- function(block) {
    vals <- lapply(c("Frecent/FMSY", "SBrecent/SBF=0", "SBrecent/SBMSY"), function(name) {
      blankless <- gsub("[[:space:]]", "", block)
      row <- block[startsWith(blankless, name) & !grepl("iTRP", block, fixed = TRUE)]
      stopifnot(length(row) == 1L)
      fields <- strsplit(row, "[[:space:]]+")[[1L]]
      value <- tail(fields, 6L)
      stopifnot(identical(paste(head(fields, -6L), collapse = ""), name),
                all(grepl("^[0-9]+[.][0-9]{2}$", value)))
      as.numeric(value)
    })
    do.call(rbind, vals)
  }
  values <- list(extract(lines[seq_len(region - 1L)]),
                 extract(lines[seq_along(lines) > combined]))
  label <- c("mean", "median", "minimum", "10th percentile", "90th percentile", "maximum")
  period <- c("2018-2021", "2019-2022", "2019-2022")
  design <- c("100-model ensemble only", "100-model ensemble plus estimation uncertainty")
  definition <- c(
    "Recent F in 2018-2021 relative to fishing mortality at MSY.",
    "Mean SB in 2019-2022 relative to the unfished average for 2012-2021.",
    "Mean SB in 2019-2022 relative to spawning biomass at MSY.")
  output <- function(i, j) {
    v <- values[[j]][i, ]
    stopifnot(all(is.finite(v)), all(diff(v[c(3, 4, 2, 5, 6)]) >= 0))
    data.frame(assessment_id = alb_2024_id, type = if (i == 1) "mortality" else "biomass",
      measure = c("F_ratio_to_Fmsy", "spawning_output_ratio_to_unfished", "SSB_ratio_to_SSBMSY")[i],
      fleet = NA_character_, survey = NA_character_, sex = NA_character_,
      region = "All model regions", season = NA_character_, year = NA_integer_,
      age = NA_real_, age_group = NA_character_, value = v, se = NA_real_,
      lwr = NA_real_, upr = NA_real_, unit = "ratio", source_type = "official_table",
      source_reference = paste("WCPFC-SC20-2024/SA-WP-02 Rev. 03, Tables 4 and 9,",
                               sources[alb_2024_report, "url"]),
      notes = paste(definition[i], "Full South Pacific. Percentiles are distribution statistics."),
      scenario = paste(design[j], period[i], label), stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, lapply(1:2, function(j) do.call(rbind, lapply(1:3, output, j = j))))
  stopifnot(nrow(out) == 36L, !anyDuplicated(out[c("measure", "scenario", "region")]))
  out
}

alb_2024_metadata <- function(assessments, candidates) {
  a <- subset(assessments, assessment_id == alb_2024_id)
  k <- subset(candidates, candidate_id == "NOAA:11688")
  stopifnot(nrow(a) == 1L, nrow(k) == 1L, a$stock_id == alb_2024_stock,
            k$matched_stock_id == alb_2024_stock, a$terminal_year == 2022L,
            a$model_version == "2.2.7.0 diagnostic reference model")
  a$notes <- paste("The 2024 assessment extends through 2022. Annual and age-specific estimates",
    "are from the diagnostic fit. Table 9 supplies 36 separate South Pacific reference statistics",
    "from 100 models, with and without estimation uncertainty. Annual limits remain unavailable.")
  k$output_evidence <- paste("The diagnostic reference model supplies annual and age-specific",
    "estimates through 2022. Rev. 03 Table 9 supplies 36 full-area statistics for three recent",
    "ratios with separate uncertainty treatments.")
  k$notes <- paste("The 2024 joint SPC/IATTC assessment spans both South Pacific regions.",
    "The official age-at-length observations remain conditional. See",
    "data-raw/source_reviews/wcpfc_south_pacific_albacore.md for diagnostic and ensemble coverage.")
  if (!grepl(alb_2024_url, k$detailed_source_url, fixed = TRUE))
    k$detailed_source_url <- paste(k$detailed_source_url, alb_2024_url, sep = "; ")
  list(assessments = a, candidates = k)
}

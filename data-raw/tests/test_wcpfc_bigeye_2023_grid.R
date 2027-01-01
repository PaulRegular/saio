# Run from the SAIO root with the reviewed WCPFC cache present.
test_bet_2023_grid <- function(root = ".", database = file.path(root, "database"),
                               cache = file.path(root, "source_cache"), reports = cache) {
  source(file.path(root, "data-raw/scripts/wcpfc_wcpo_bigeye/recover_2023_grid.R"), local = TRUE)
  m <- bet_2023_sources(root, cache, reports)
  read_table <- function(file) read.csv(file.path(database, paste0(file, ".csv")),
    check.names = FALSE, na.strings = c("", "NA"), stringsAsFactors = FALSE)
  # Limit the check to the original whole-stock SB series and this supplement.
  path <- file.path(database, "outputs.csv")
  con <- file(path, "rb")
  on.exit(close(con))
  header <- readLines(con, n = 1L)
  selected <- character()
  repeat {
    x <- readLines(con, n = 25000L, warn = FALSE)
    if (!length(x)) break
    x <- x[grepl('^"?wcpfc_wcpo_bigeye_2023"?,', x)]
    selected <- c(selected, x[grepl("54-model grid|spawning_potential_biomass", x)])
  }
  all <- read.csv(text = paste(c(header, selected), collapse = "\n"),
    check.names = FALSE, na.strings = c("", "NA"), stringsAsFactors = FALSE)
  grid <- subset(all, !is.na(scenario) & startsWith(scenario, "54-model grid"))
  diagnostic <- subset(all, is.na(scenario) & is.na(region) & is.na(season) &
                         measure == "spawning_potential_biomass")
  stopifnot(nrow(grid) == 88L, nrow(diagnostic) == 70L, all(is.na(grid$se)),
            all(is.na(grid$lwr)), all(is.na(grid$upr)), all(is.na(grid$age)),
            all(grid$source_type == "native_model"),
            all(grepl(bet_2023_revision, grid$source_reference, fixed = TRUE)))
  series <- subset(grid, scenario == "54-model grid median")
  series <- series[order(series$year), ]
  raw <- read.csv(m["median_sb_time_series.csv", "path"])
  stopifnot(identical(series$year, 1952:2021), identical(series$year, raw$Year),
            all(series$unit == "metric tonnes"), all(series$value == raw$SB),
            all(series$value[c(1, 35, 70)] == c(2313998.325, 1043618.45, 657472.85)),
            abs(diagnostic$value[diagnostic$year == 2021L] - 768677.675) < 1e-6)
  estimates <- read.csv(m["estimation_uncertainty.csv","path"], check.names = FALSE)
  ratios <- subset(grid, unit == "ratio")
  stopifnot(nrow(ratios) == 18L, all(is.na(ratios$year)))
  # Compare every published column against the lower block of Table 5.
  pages <- pdftools::pdf_text(m["SC19-SA-WP-05_BET_2023_Rev02.pdf","path"])
  page <- grep("Table 5: Summary of reference points over the 54", pages, value = TRUE)
  stopifnot(length(page) == 1L, any(grepl("Figure 64: .*spawning potential", pages)))
  block <- strsplit(page, "Including estimation uncertainty", fixed = TRUE)[[1L]][2L]
  numbers <- as.numeric(regmatches(block, gregexpr("[0-9]+[.][0-9]{2}", block))[[1L]])
  stopifnot(length(numbers) == 18L)
  printed <- matrix(numbers, ncol = 6L, byrow = TRUE)
  fields <- c("Mean", "Median", "Min", "10%ile", "90%ile", "Max")
  descriptors <- c("mean", "median", "minimum", "10th percentile", "90th percentile", "maximum")
  for (i in 1:3) {
    measure_id <- c("spawning_output_ratio_to_unfished", "F_ratio_to_Fmsy", "SSB_ratio_to_SSBMSY")[i]
    years <- if (i == 2L) "2017-2020" else "2018-2021"
    ss <- subset(ratios, measure == measure_id)
    labels <- paste("54-model grid plus estimation uncertainty", years, descriptors)
    v <- ss$value[match(labels, ss$scenario)]
    refpt <- c("depletion", "ffmsy", "sbsbmsy")[i]
    direct <- unlist(estimates[estimates$Refpt == refpt, fields])
    stopifnot(nrow(ss) == 6L, all(v == direct), all(abs(v - printed[i, ]) < 0.005))
  }
  # Re-run the importer, including metadata, and check all fields after CSV storage.
  key <- function(x) paste(x$measure, x$scenario, x$year)
  imported <- bet_2023_grid(m)
  at <- match(key(imported), key(grid))
  stopifnot(!anyNA(at), !anyDuplicated(key(grid)))
  for (column in names(imported))
    stopifnot(identical(as.character(imported[[column]]), as.character(grid[[column]][at])))
  a <- subset(read_table("assessments"), assessment_id == bet_2023_id)
  h <- subset(read_table("assumptions"), assessment_id == bet_2023_id & setting == "advice_basis")
  k <- subset(read_table("candidates"), candidate_id == "NOAA:11684")
  stopifnot(a$is_current, a$is_applied, a$outputs_status == "partial",
            k$import_status == "partial", grepl("54-model", h$value, fixed = TRUE),
            identical(bet_2023_metadata(a,h,k), list(assessments = a, assumptions = h, candidates = k)))
  cat("WCPFC bigeye 2023 grid, Table 5 and distinct diagnostic series verified.\n")
}

if (sys.nframe() == 0L) test_bet_2023_grid()

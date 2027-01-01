# Tests for the 2024 South Pacific albacore management ensemble.
test_alb_2024_ensemble <- function(root = ".", database = file.path(root, "database"),
                                   cache = file.path(root, "source_cache"), reports = cache) {
  source(file.path(root, "data-raw/scripts/wcpfc_south_pacific_albacore/recover_2024_ensemble.R"),
         local = TRUE)
  src <- alb_2024_sources(root, cache, reports)
  read_table <- function(name) read.csv(file.path(database, paste0(name, ".csv")),
    check.names = FALSE, na.strings = c("", "NA"), stringsAsFactors = FALSE)
  con <- file(file.path(database, "outputs.csv"), "rb")
  on.exit(close(con))
  selected <- readLines(con, n = 1L)
  repeat {
    chunk <- readLines(con, n = 25000L, warn = FALSE)
    if (!length(chunk)) break
    selected <- c(selected, chunk[grepl('^"?wcpfc_south_pacific_albacore_2024"?,', chunk)])
  }
  outputs <- read.csv(text = paste(selected, collapse = "\n"),
                      check.names = FALSE, na.strings = c("", "NA"))
  x <- subset(outputs, !is.na(scenario))
  stopifnot(nrow(outputs) == 6798L, nrow(x) == 36L,
    all(x$region == "All model regions"), all(x$unit == "ratio"),
    all(is.na(x$year)), all(is.na(x$age)), all(is.na(x$lwr)), all(is.na(x$upr)),
    all(is.na(x$se)), all(x$source_type == "official_table"))
  # SC20 Outcomes, WCPFC21-2024-SC20-01, Table SPA-01, pages 14-15.
  # https://meetings.wcpfc.int/file/16838/download#page=14
  # Independent transcription. Means, medians, minima, P10, P90 and maxima.
  # The first three rows exclude estimation uncertainty. The last three include it.
  tab <- rbind(
    c(0.22, 0.18, 0.04, 0.06, 0.44, 0.82),
    c(0.48, 0.48, 0.27, 0.37, 0.62, 0.65),
    c(3.30, 3.06, 1.54, 2.10, 5.23, 6.34),
    c(0.23, 0.18, 0.03, 0.06, 0.44, 1.00),
    c(0.48, 0.48, 0.23, 0.36, 0.62, 0.77),
    c(3.32, 3.02, 1.20, 2.04, 5.21, 8.96))
  keys <- c("F_ratio_to_Fmsy", "spawning_output_ratio_to_unfished", "SSB_ratio_to_SSBMSY")
  stats <- c("mean", "median", "minimum", "10th percentile", "90th percentile", "maximum")
  for (i in 1:6) {
    j <- (i - 1L) %% 3L + 1L
    design <- if (i < 4L) "100-model ensemble only" else "100-model ensemble plus estimation uncertainty"
    periods <- if (j == 1L) "2018-2021" else "2019-2022"
    labels <- paste(design, periods, stats)
    u <- subset(x, measure == keys[j] & scenario %in% labels)
    stopifnot(nrow(u) == 6L, all(u$value[match(labels, u$scenario)] == tab[i, ]))
  }

  # SPC's published selection and fields in estimate_uncertainty.R.
  # Use member point estimates only. The uncertainty block comes from the report.
  rows <- read.csv(src["results_2024-08-07.csv", "path"], check.names = FALSE)
  accepted <- subset(rows, CPUE == "north.WCPO" & negvals == 0 & LF.NZ.troll.Samp.14.16 < -120)
  stopifnot(nrow(rows) == 100L, identical(sort(accepted$Model), 1:100))
  summary_stats <- function(v) c(mean(v), median(v), min(v),
    quantile(v, c(0.1, 0.9), names = FALSE, type = 7), max(v))
  from_members <- t(vapply(accepted[c("Frecent.Fmsy", "Sbrecent.SBF0", "SB.SBmsy")],
                             summary_stats, numeric(6)))
  # The maximum of SB/SBMSY is printed as 6.34 from a member value of 6.335.
  stopifnot(max(abs(from_members - tab[1:3, ])) <= 0.005000001)
  imported <- alb_2024_ensemble(src)
  key <- function(z) paste(z$measure, z$scenario, z$region)
  at <- match(key(imported), key(x))
  stopifnot(!anyNA(at), !anyDuplicated(key(x)))
  for (column in names(imported))
    stopifnot(identical(as.character(imported[[column]]), as.character(x[[column]][at])))
  a <- subset(read_table("assessments"), assessment_id == alb_2024_id)
  k <- subset(read_table("candidates"), candidate_id == "NOAA:11688")
  stopifnot(a$is_current, a$is_applied, a$outputs_status == "partial",
            k$import_status == "partial",
            identical(alb_2024_metadata(a,k), list(assessments = a, candidates = k)))
  cat("Full South Pacific albacore ensemble, SC20 Table SPA-01 and diagnostic separation verified.\n")
}

if (sys.nframe() == 0L) test_alb_2024_ensemble()

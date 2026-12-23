root <- "."
database <- file.path(root, "database")
cache <- file.path(root, "source_cache/shared/ices_greenland_cod_2026")
assessment_id <- "ices_cod_west_greenland_inshore_2026"
stock_id <- "ices_cod_west_greenland_inshore"
candidate_id <- "ICES:cod.21.1.isc"
candidate_unit_id <- "ices_cod_west_greenland_inshore"
report_url <- "https://doi.org/10.17895/ices.pub.32414577"
report_ref <- paste0(
  "ICES NWWG 2026, chapter 15, Table 15.3.1, pp. 204-205; ",
  "cached file nwwg_2026_northwest_greenland_inshore_cod.pdf"
)
run_url <- paste0(
  "https://stockassessment.org/datadisk/stockassessment/userdirs/user3/",
  "NWWG26_N-WISC_v1/run/model.RData"
)

if (!dir.exists(cache)) stop("The reviewed Greenland cod source cache is missing.", call. = FALSE)
source(file.path(root, "data-raw/scripts/shared/pacific_tables.R"))
source(file.path(root, "data-raw/scripts/shared/candidate_register_io.R"))

sha256_file <- function(path) {
  result <- system2(
    "certutil.exe",
    c("-hashfile", shQuote(path), "SHA256"),
    stdout = TRUE
  )
  hashes <- tolower(trimws(grep(
    "^[[:space:]]*[[:xdigit:]]{64}[[:space:]]*$", result, value = TRUE
  )))
  if (length(hashes) != 1L) stop("Could not verify SHA-256 for ", path, call. = FALSE)
  hashes
}

summary_file <- "assessment_summary_2026.csv"
summary_path <- file.path(cache, summary_file)
report_file <- "nwwg_2026_northwest_greenland_inshore_cod.pdf"
report_path <- file.path(cache, report_file)
if (!file.exists(summary_path) || !file.exists(report_path)) {
  stop("The cached assessment table or report chapter is missing.", call. = FALSE)
}

manifest_path <- file.path(cache, "sources.csv")
manifest <- utils::read.csv(
  manifest_path, stringsAsFactors = FALSE,
  na.strings = c("", "NA"), check.names = FALSE
)
report_row <- match(report_file, manifest$file)
if (is.na(report_row) ||
    as.numeric(manifest$bytes[report_row]) != file.info(report_path)$size ||
    tolower(manifest$sha256[report_row]) != sha256_file(report_path)) {
  stop("The cached inshore report chapter does not match its source manifest.", call. = FALSE)
}
summary_row <- data.frame(
  file = summary_file,
  url = report_url,
  retrieved_on = "2026-11-03",
  bytes = file.info(summary_path)$size,
  sha256 = sha256_file(summary_path),
  stringsAsFactors = FALSE
)
summary_manifest_row <- match(summary_file, manifest$file)
if (is.na(summary_manifest_row)) {
  manifest <- rbind(manifest, summary_row)
} else if (
  as.numeric(manifest$bytes[summary_manifest_row]) != as.numeric(summary_row$bytes) ||
    tolower(manifest$sha256[summary_manifest_row]) != tolower(summary_row$sha256)
) {
  stop("The transcribed report table changed after it was recorded.", call. = FALSE)
}
manifest_tmp <- tempfile(fileext = ".csv", tmpdir = cache)
utils::write.csv(manifest, manifest_tmp, row.names = FALSE, na = "")
if (!file.copy(manifest_tmp, manifest_path, overwrite = TRUE)) {
  stop("Could not update the local source manifest.", call. = FALSE)
}
unlink(manifest_tmp)

source_table <- utils::read.csv(
  summary_path, stringsAsFactors = FALSE,
  na.strings = c("", "NA"), check.names = FALSE
)
if (!identical(as.integer(source_table$year), 2000:2025) ||
    nrow(source_table) != 26L ||
    sum(is.finite(source_table$total_catch)) != 25L ||
    any(source_table$recruitment_lwr > source_table$recruitment) ||
    any(source_table$recruitment > source_table$recruitment_upr) ||
    any(source_table$ssb_lwr > source_table$ssb) ||
    any(source_table$ssb > source_table$ssb_upr) ||
    any(source_table$fbar_lwr > source_table$fbar) ||
    any(source_table$fbar > source_table$fbar_upr)) {
  stop("The transcribed historical assessment table failed coverage or interval checks.", call. = FALSE)
}
if (source_table$recruitment[source_table$year == 2025L] != 7294 ||
    source_table$ssb[source_table$year == 2025L] != 10112 ||
    source_table$fbar[source_table$year == 2025L] != 0.78 ||
    source_table$total_catch[source_table$year == 2025L] != 6360 ||
    is.finite(source_table$total_catch[source_table$year == 2001L])) {
  stop("The 2025 or unsampled 2001 values do not match report Table 15.3.1.", call. = FALSE)
}

assessments_existing <- utils::read.csv(
  file.path(database, "assessments.csv"), stringsAsFactors = FALSE,
  check.names = FALSE
)
stocks_existing <- utils::read.csv(
  file.path(database, "stocks.csv"), stringsAsFactors = FALSE,
  check.names = FALSE
)

output_rows <- function(type, measure, value_column, unit,
                        lower_column = NULL, upper_column = NULL,
                        age = NA_integer_, age_group = "",
                        notes = "") {
  value <- source_table[[value_column]]
  keep <- is.finite(value)
  lower <- if (is.null(lower_column)) rep(NA_real_, nrow(source_table)) else source_table[[lower_column]]
  upper <- if (is.null(upper_column)) rep(NA_real_, nrow(source_table)) else source_table[[upper_column]]
  pacific_database_row(
    "outputs", n = sum(keep),
    assessment_id = assessment_id,
    type = type, measure = measure,
    fleet = "", survey = "", sex = "",
    region = "N-WISC (NAFO Divisions 1A-1C)", season = "",
    year = as.integer(source_table$year[keep]), age = age,
    age_group = age_group, value = value[keep],
    se = NA_real_, lwr = lower[keep], upr = upper[keep],
    unit = unit, source_type = "official_table",
    source_reference = report_ref, notes = notes
  )
}

outputs <- do.call(rbind, list(
  output_rows(
    "biomass", "SSB", "ssb", "tonnes",
    "ssb_lwr", "ssb_upr",
    notes = "Point estimate as reported; lower and upper values are 95% confidence limits. This historical series is for N-WISC only."
  ),
  output_rows(
    "recruitment", "recruitment", "recruitment", "thousand fish",
    "recruitment_lwr", "recruitment_upr",
    age = 2L,
    notes = "Age-2 recruitment; point estimate as reported; lower and upper values are 95% confidence limits. This historical series is for N-WISC only."
  ),
  output_rows(
    "mortality", "Fbar", "fbar", "per year",
    "fbar_lwr", "fbar_upr",
    age_group = "5-8",
    notes = "Mean fishing mortality for ages 5-8; point estimate as reported; lower and upper values are 95% confidence limits. This historical series is for N-WISC only."
  ),
  output_rows(
    "catch", "total_catch", "total_catch", "tonnes",
    notes = "Total reported N-WISC catch. The report has no stock-split catch value for 2001 because no commercial fishery samples were available; no value is imputed."
  )
))

assumption_rows <- function(component, setting, value, source_reference, notes = "", survey = "") {
  pacific_database_row(
    "assumptions",
    assessment_id = assessment_id, component = component,
    fleet = "", survey = survey, sex = "",
    region = "N-WISC (NAFO Divisions 1A-1C)", season = "",
    setting = setting, value = value,
    source_reference = source_reference, notes = notes
  )
}
assumptions <- do.call(rbind, list(
  assumption_rows(
    "population", "model_years", "2000-2025",
    "ICES NWWG 2026, chapter 15, sections 15.1 and 15.3",
    "The reported SAM time series begins in 2000 and is fitted through 2025."
  ),
  assumption_rows(
    "population", "model_age_range", "unknown",
    report_ref,
    "The chapter refers to an input data annex but does not give the full model age range. The production run input files could not be retrieved in this environment."
  ),
  assumption_rows(
    "catch", "catch_at_age_construction", "Calculated annually from commercial catch data",
    "ICES NWWG 2026, chapter 15, section 15.2.1.3",
    "The report points to Buch et al. 2026b for values. The numeric catch-at-age array was not found in the cached chapter or retrieved from the public run."
  ),
  assumption_rows(
    "population", "genetic_stock_allocation", "Commercial and survey data split using a generalized additive model",
    "ICES NWWG 2026, chapter 15, section 15.2.1.7",
    "The advice unit contains separate N-WISC and S-WISC components; this imported assessment contains N-WISC data only."
  ),
  assumption_rows(
    "survey", "survey_description", "Annual multimesh gillnet survey in NAFO Division 1B, designed to target cod ages 2-3",
    "ICES NWWG 2026, chapter 15, section 15.2.1.6",
    "The report describes an area 1B CPUE index for 2002-2024 but does not provide the numeric age-index series or exact survey timing fraction.",
    survey = "West Greenland inshore multimesh gillnet survey"
  ),
  assumption_rows(
    "catch_weight", "catch_weight_at_age_source", "Commercial catch and gillnet survey samples",
    "ICES NWWG 2026, chapter 15, section 15.2.1.4",
    "Commercial catch samples are described as low and sporadic; annual numeric age arrays are referenced to Buch et al. 2026b but not recovered."
  ),
  assumption_rows(
    "biology", "stock_weight_at_age_source", "Greenland gillnet survey",
    "ICES NWWG 2026, chapter 15, section 15.2.1.4",
    "Numeric age-specific values are referenced to Buch et al. 2026b but not recovered."
  ),
  assumption_rows(
    "biology", "maturity_at_age", "Fixed between years",
    "ICES NWWG 2026, chapter 15, section 15.2.1.5",
    "The chapter does not print numeric maturity values."
  ),
  assumption_rows(
    "M", "natural_mortality", "Fixed M = 0.2 per year for all ages",
    "ICES NWWG 2026, chapter 15, Table 15.7.1, p. 205",
    "M is fixed, not estimated; no age-specific M output is reported."
  ),
  assumption_rows(
    "recruitment", "recruitment_process", "Piecewise constant with periods 2000-2010 and 2011-2024",
    "ICES NWWG 2026, chapter 15, section 15.3.1.1, p. 199",
    "The 2026 report says this replaced a plain random-walk process; exact model code was not recovered."
  ),
  assumption_rows(
    "survey", "sampling_time_fraction_year", "unknown",
    "ICES NWWG 2026, chapter 15, section 15.2.1.6",
    "The report identifies the survey as annual but gives no fractional-year timing; no value is assigned.",
    survey = "West Greenland inshore multimesh gillnet survey"
  ),
  assumption_rows(
    "assessment_output", "confidence_intervals", "95% confidence intervals for SSB, age-2 recruitment, and Fbar ages 5-8",
    report_ref,
    "The table's low and high columns are reported as 95% confidence limits; no standard errors are reported."
  )
))

stock <- pacific_database_row(
  "stocks",
  stock_id = stock_id, charbonneau_id = "", authority = "ICES",
  authority_stock_id = "cod.21.1.isc",
  scientific_name = "Gadus morhua",
  common_name = "Atlantic cod",
  area = "NAFO Subarea 1 (West Greenland inshore)",
  region = "West Greenland",
  ocean = "Northwest Atlantic",
  notes = paste(
    "The 2026 ICES advice unit cod.21.1.isc includes northern N-WISC and southern S-WISC components.",
    "This stock row represents the inshore advice unit; imported assessment outputs are explicitly scoped to N-WISC (NAFO Divisions 1A-1C).",
    "S-WISC was not supported by an analytical assessment used for official advice in 2026 and is not included."
  )
)
assessment <- pacific_database_row(
  "assessments",
  assessment_id = assessment_id, stock_id = stock_id,
  assessment_year = 2026L, terminal_year = 2025L,
  estimate_terminal_year = 2025L,
  assessment_type = "annual_assessment",
  model_family = "SAM",
  model_version = "NWWG26_N-WISC_v1",
  is_current = TRUE, is_applied = TRUE, framework_year = 2023L,
  assessment_url = report_url,
  framework_url = "https://doi.org/10.17895/ices.pub.22683151",
  data_url = run_url,
  model_url = run_url, repository_url = "",
  assumptions_status = "partial", inputs_status = "partial",
  outputs_status = "partial",
  notes = "NWWG26_N-WISC_v1 reproduces all 26 years of reported SSB, recruitment and Fbar within printing precision. SAM supplies catch and survey age arrays, weights, maturity, fixed M and N and F estimates. Fitted weight surfaces are separate from measured weights. The chapter names the earlier NWWG25_N-WISC. Only the 2026 N-WISC analytical component is included. S-WISC and SAG key 20951 are excluded."
)

source("data-raw/scripts/shared/ices_cod_states.R")
native <- greenland_cod(assessment, assumptions, outputs)
inputs <- native$inputs
outputs <- native$outputs
assumptions <- native$assumptions

replace_table_row <- function(path, row_index, row, key_column, key) {
  if (nrow(row) != 1L) stop("Expected one discovery register row.", call. = FALSE)
  bytes <- readBin(path, "raw", n = file.info(path)$size)
  bounds <- csv_record_bounds(bytes)
  existing <- utils::read.csv(
    path, stringsAsFactors = FALSE, na.strings = c("", "NA"),
    check.names = FALSE
  )
  if (!key_column %in% names(existing) ||
      row_index < 1L || row_index > nrow(existing) ||
      !identical(as.character(existing[[key_column]][row_index]), key)) {
    stop("Discovery register row identity does not match ", key, ".", call. = FALSE)
  }
  record_index <- as.integer(row_index) + 1L
  if (record_index < 2L || record_index > length(bounds$start)) {
    stop("Discovery register row index is out of range.", call. = FALSE)
  }

  temporary <- tempfile(fileext = ".csv")
  on.exit(unlink(temporary), add = TRUE)
  write.table(row, temporary, sep = ",", row.names = FALSE, col.names = FALSE,
              quote = TRUE, na = "", qmethod = "double", eol = "
")
  replacement <- readBin(temporary, "raw", n = file.info(temporary)$size)
  if (length(replacement) && tail(replacement, 1L) == as.raw(10L)) {
    replacement <- replacement[-length(replacement)]
  }
  if (length(replacement) && tail(replacement, 1L) == as.raw(13L)) {
    replacement <- replacement[-length(replacement)]
  }
  first <- bounds$start[record_index]
  last <- bounds$end[record_index]
  next_byte <- last + 1L
  has_carriage_return <- FALSE
  while (next_byte <= length(bytes) && bytes[next_byte] == as.raw(13L)) {
    has_carriage_return <- TRUE
    next_byte <- next_byte + 1L
  }
  line_ending <- raw(0L)
  if (next_byte <= length(bytes) && bytes[next_byte] == as.raw(10L)) {
    line_ending <- c(if (has_carriage_return) as.raw(13L) else raw(0L), as.raw(10L))
    last <- next_byte
    replacement <- c(replacement, line_ending)
  }
  before <- if (first > 1L) bytes[seq_len(first - 1L)] else raw(0L)
  after <- if (last < length(bytes)) bytes[(last + 1L):length(bytes)] else raw(0L)
  original <- bytes
  writeBin(c(before, replacement, after), path)
  updated <- tryCatch(
    utils::read.csv(path, stringsAsFactors = FALSE, na.strings = c("", "NA"),
                    check.names = FALSE),
    error = function(e) NULL
  )
  valid <- !is.null(updated) &&
    nrow(updated) == length(bounds$start) - 1L &&
    sum(updated[[key_column]] == key, na.rm = TRUE) == 1L &&
    identical(as.character(updated[[key_column]][as.integer(row_index)]), key)
  if (!valid) {
    writeBin(original, path)
    stop("Discovery CSV failed its row-count or key check.", call. = FALSE)
  }
  invisible(NULL)
}

stock_row_count <- sum(stocks_existing$stock_id == stock_id, na.rm = TRUE)
assessment_row_count <- sum(assessments_existing$assessment_id == assessment_id, na.rm = TRUE)
if (stock_row_count == 0L && assessment_row_count == 0L) {
  append_pacific_case(
    stock, assessment, assumptions,
    inputs = inputs, outputs
  )
} else {
  if (stock_row_count != 1L || assessment_row_count != 1L) {
    stop("The Greenland inshore cod stock or assessment is duplicated or only partly imported.", call. = FALSE)
  }
  inputs_existing <- utils::read.csv(
    file.path(database, "inputs.csv"), stringsAsFactors = FALSE,
    check.names = FALSE
  )
  assumptions_existing <- utils::read.csv(
    file.path(database, "assumptions.csv"), stringsAsFactors = FALSE,
    check.names = FALSE
  )
  outputs_existing <- utils::read.csv(
    file.path(database, "outputs.csv"), stringsAsFactors = FALSE,
    check.names = FALSE
  )
  if (sum(inputs_existing$assessment_id == assessment_id, na.rm = TRUE) != nrow(inputs) ||
      sum(assumptions_existing$assessment_id == assessment_id, na.rm = TRUE) != nrow(assumptions) ||
      sum(outputs_existing$assessment_id == assessment_id, na.rm = TRUE) != nrow(outputs)) {
    stop("Existing Greenland inshore cod rows do not match the verified import; refusing to append duplicates.", call. = FALSE)
  }
}
if (stock_row_count == 1L) {
  stock_row <- which(stocks_existing$stock_id == stock_id)
  replace_table_row(
    file.path(database, "stocks.csv"), stock_row, stock,
    "stock_id", stock_id
  )
}

candidate_path <- file.path(root, "database/candidates.csv")
candidates <- utils::read.csv(
  candidate_path, stringsAsFactors = FALSE, na.strings = c("", "NA"),
  check.names = FALSE
)
candidate_row <- which(candidates$candidate_id == candidate_id)
if (length(candidate_row) != 1L) stop("Expected one inshore cod candidate row.", call. = FALSE)
candidates$import_status[candidate_row] <- "partial"
candidates$catch_age_evidence[candidate_row] <- "NWWG26_N-WISC_v1 catch in thousand fish at ages 3-10+. Missing stock allocation in 2001."
candidates$survey_age_evidence[candidate_row] <- "Gillnet ages 2-8. SAM likelihood inputs in native index units."
candidates$weights_evidence[candidate_row] <- "Measured and fitted stock and catch weights retained separately."
candidates$maturity_evidence[candidate_row] <- "Annual SAM maturity proportions for ages 2-10+."
candidates$mortality_evidence[candidate_row] <- "Fixed M = 0.2 per year at all ages."
candidates$timing_evidence[candidate_row] <- "GillnetSurveyIndex 0.55"
candidates$output_evidence[candidate_row] <- "Reported summaries plus SAM N, F and fitted weight surfaces with uncertainty."
candidates$notes[candidate_row] <- "NWWG26_N-WISC_v1 reproduces all 26 years of reported SSB, recruitment and Fbar within printing precision. SAM supplies catch and survey age arrays, weights, maturity, fixed M and N and F estimates. Fitted weight surfaces are separate from measured weights. The chapter names the earlier NWWG25_N-WISC. Only the 2026 N-WISC analytical component is included. S-WISC and SAG key 20951 are excluded."
replace_candidate_register_row(candidate_path, candidate_row, candidates[candidate_row, , drop = FALSE], candidate_id)



cat(
  "Imported partial West Greenland inshore cod source records:",
  nrow(assumptions), "assumptions and", nrow(outputs), "outputs; no age-specific input arrays were recovered.\n"
)

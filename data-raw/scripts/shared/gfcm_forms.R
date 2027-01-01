# GFCM English Stock Assessment Forms with separate reporting and reference years.
gfcm_form <- function(stock, code, sea, terminal, type, family, version, benchmark = NA_integer_,
                      reporting = 2021L, reference = as.character(terminal)) {
  id <- paste(stock, reporting, sep = "_")
  manifest <- read.csv(file.path("data-raw/provenance", id, "sources.csv"))
  path <- file.path("source_cache", stock, id, manifest$file)
  stopifnot(nrow(manifest) == 1, startsWith(manifest$file, code),
            file.size(path) == manifest$bytes,
            digest::digest(readBin(path, "raw", file.size(path)), "sha256",
                           serialize = FALSE) == manifest$sha256)
  pdf <- pdftools::pdf_text(path)
  lines <- function(pages) {
    x <- trimws(gsub("[[:space:]]+", " ", unlist(strsplit(pdf[pages], "\n"))))
    x[nzchar(x)]
  }
  stopifnot(any(grepl(paste0("Reporting year: *", reporting), lines(1), ignore.case = TRUE)),
            any(grepl(paste0("Reference year: *", reference), lines(1), ignore.case = TRUE)))
  register <- read.csv("database/candidates.csv", colClasses = "character", na.strings = "")
  row <- register[register$candidate_id == paste0("GFCM:", code), ]
  stopifnot(nrow(row) == 1L, row$candidate_unit_id == stock,
            is.na(row$matched_stock_id) || row$matched_stock_id == stock)
  stocks <- data.frame(stock_id = stock, charbonneau_id = "", authority = "GFCM",
    authority_stock_id = code, scientific_name = row$scientific_name, common_name = row$stock_name,
    area = row$assessment_area, region = sub(",.*", "", row$assessment_area), ocean = sea, notes = row$notes)
  assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = reporting,
    terminal_year = terminal, estimate_terminal_year = terminal, assessment_type = type,
    model_family = family, model_version = version, is_current = TRUE, is_applied = TRUE,
    framework_year = benchmark, assessment_url = manifest$url, framework_url = "", data_url = manifest$url,
    model_url = "", repository_url = "", assumptions_status = "partial",
    inputs_status = "partial", outputs_status = "partial",
    notes = paste0("Selected detailed SAF. Newer advice separate. See data-raw/source_reviews/", stock, ".md."))
  ref <- function(label) paste("GFCM SAF", reporting, code, label)
  input <- function(type, measure, basis, year, age, value, unit, label, fleet = "", survey = "",
                    sex = "", season = "", notes = "", transformation = "none") {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex, region = "", season,
      year, year_basis = ifelse(is.na(year), "", "calendar_year"), age, value, unit, sampling_time = NA_real_,
      source_type = "official_table", source_reference = ref(label), transformation, notes,
      observation_id = "", length_bin = NA, length_bin_lower = NA, length_bin_upper = NA,
      sample_size = NA, age_error = NA, partition = "", weight_bin = NA)
  }
  matrix_input <- function(x, years, ages, type, label, survey = "", unit = NULL, ...) {
    stopifnot(is.matrix(x), is.numeric(x), nrow(x) == length(years), ncol(x) == length(ages))
    measure <- if (type == "catch_weight") "weight_at_age" else "numbers_at_age"
    basis <- switch(type, catch = "numbers", catch_weight = "kg_per_fish", index = "index_scale")
    if (is.null(unit)) unit <- switch(type, catch = "thousand fish", catch_weight = "kg/fish", index = "native index")
    input(type, measure, basis, rep(years, each = ncol(x)), rep(ages, nrow(x)),
          as.vector(t(x)), unit, label, fleet = if (type == "index") "" else "Total", survey = survey, ...)
  }
  output <- function(type, measure, year, value, unit, label, age = NA, ages = "", low = NA, high = NA,
                     notes = "", source = "official_table") {
    data.frame(assessment_id = id, type, measure, fleet = "", survey = "", sex = "", region = "", season = "",
      year, age, age_group = ages, value, se = NA_real_, lwr = low, upr = high, unit,
      source_type = source, source_reference = ref(label), notes, scenario = "")
  }
  sam <- function(x, years, label, recruit_age, fages, note) {
    stopifnot(all(x[,1] == years), ncol(x) == 16L)
    one <- function(j, type, measure, unit, ...) {
      output(type, measure, years, x[,j], unit, label, low = x[,j+1], high = x[,j+2],
             notes = paste("Reported mean and bounds. Interval level unspecified.", note), ...)
    }
    rbind(one(2,"recruitment","recruitment","thousand fish",age = recruit_age),
          one(5,"biomass","total_biomass","t"), one(8,"biomass","SSB","t"),
          one(11,"catch","landings_biomass","t"), one(14,"mortality","Fbar","yr-1",ages = fages))
  }
  assumption <- function(component, setting, value, label, survey = "") {
    data.frame(assessment_id = id, component, fleet = "", survey, sex = "", region = "",
      season = "", setting, value, source_reference = ref(label), notes = "")
  }
  list(stocks = stocks, assessments = assessments, lines = lines, input = input, matrix_input = matrix_input,
       output = output, sam = sam, assumption = assumption, pdf = pdf, path = path)
}

# Default to reading the source alone. Use --write only for a new stock.
gfcm_records <- function(form, inputs, outputs, assumptions) {
  out <- c(form[c("stocks","assessments")], list(assumptions = assumptions, inputs = inputs, outputs = outputs))
  stopifnot(all(is.finite(outputs$value)))
  for (k in names(out)) {
    file <- file.path("database", paste0(k, ".csv"))
    stopifnot(identical(names(out[[k]]), names(read.csv(text = readLines(file, n = 1L)))))
  }
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
    register <- "database/candidates.csv"
    candidates <- read.csv(register, colClasses = "character", na.strings = "")
    stock <- out$stocks$stock_id
    i <- which(candidates$candidate_unit_id == stock)
    existing <- read.csv("database/stocks.csv")
    stopifnot(length(i) == 1L, !stock %in% existing$stock_id,
              !out$stocks$authority_stock_id %in% existing$authority_stock_id)
    row <- candidates[i, ]
    row$matched_stock_id <- stock
    row$match_status <- "matched"
    row$import_status <- "partial"
    row$eligibility <- "eligible"
    source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
    for (k in names(out)) write.table(out[[k]], file.path("database", paste0(k, ".csv")),
      append = TRUE, row.names = FALSE, col.names = FALSE, na = "", sep = ",", qmethod = "double")
    replace_candidate_register_row(register, i, row, row$candidate_id)
  }
  out
}

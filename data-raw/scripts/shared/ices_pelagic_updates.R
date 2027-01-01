# Read only the ICES advice series and the English working group report for one run.
pelagic_run <- function(stock, year, code, name, area, region, group, family, version, benchmark,
                         first, last, ra, fages, key, report_doi, revision, framework = "") {
  id <- paste0(stock, "_", year)
  cache <- file.path("source_cache", stock, id)
  manifest <- read.csv(file.path("data-raw/provenance", id, "sources.csv"))
  paths <- setNames(file.path(cache, manifest$file), basename(manifest$file))
  pdf <- if (group == "HAWG") "HAWG_2026.pdf" else "report.pdf"
  used <- c("sag.xml", pdf, if (group == "HAWG") "TAF_data.R" else "data.R",
            if (group == "WGWIDE") {
              if (year == 2026) "model_final.R" else "model_main.R"
            })
  for (file in used) {
    i <- which(names(paths) == file)
    stopifnot(length(i) == 1L, file.size(paths[i]) == manifest$bytes[i],
      digest::digest(readBin(paths[[file]], "raw", file.size(paths[i])), algo = "sha256",
                     serialize = FALSE) == tolower(manifest$sha256[i]))
  }
  url <- paste0("https://sag.ices.dk/SAG_API/StockXmlDownload/", key)
  xml <- xml2::read_xml(paths[["sag.xml"]])
  field <- function(x) xml2::xml_text(xml2::xml_find_first(xml, paste0("//", x)))
  ci <- if (group == "HAWG") "90%" else "95%"
  stopifnot(manifest$url[match("sag.xml", names(paths))] == url,
            field("StockCode") == code, field("AssessmentYear") == year,
            field("Purpose") == "Advice", field("RecruitmentAge") == ra,
            field("ConfidenceIntervalDefinition") == ci, grepl(fages, field("Fage"), fixed = TRUE))
  annual <- xml2::xml_find_all(xml, "//Fish_Data")
  series <- function(x) as.numeric(xml2::xml_text(xml2::xml_find_first(annual, x)))
  yr <- first:last
  stopifnot(identical(as.integer(series("Year")), first:year))
  report <- pdftools::pdf_text(paths[[pdf]])
  lines <- function(page) {
    x <- trimws(gsub("[[:space:]]+", " ", unlist(strsplit(report[page], "\n"))))
    x[nzchar(x)]
  }
  # Some reports split tables across page breaks and reprint the heading.
  panel <- function(pages, years, n, start = NULL, end = NULL) {
    x <- lines(pages)
    if (!is.null(start)) x <- x[seq.int(match(TRUE, startsWith(x, start)), length(x))]
    if (!is.null(end)) x <- x[seq_len(match(TRUE, startsWith(x, end)) - 1L)]
    x <- grep("^(19|20)[0-9]{2} [-0-9.]", x, value = TRUE)
    x <- x[as.integer(substr(x, 1, 4)) %in% years]
    a <- as.matrix(read.table(text = x, na.strings = c("NA", "-")))
    stopifnot(identical(as.integer(a[, 1]), years), ncol(a) == n + 1, is.numeric(a))
    a[, -1, drop = FALSE]
  }
  origin <- paste("ICES", group, year)
  ref <- function(label) paste(origin, "Table", label)
  sag <- paste("ICES SAG", key)
  candidate <- read.csv("database/candidates.csv", colClasses = "character", na.strings = "")
  candidate <- candidate[candidate$candidate_id == paste0("ICES:", code), ]
  stopifnot(nrow(candidate) == 1L, candidate$candidate_unit_id == stock,
            is.na(candidate$matched_stock_id) || candidate$matched_stock_id == stock)
  stocks <- data.frame(stock_id = stock, charbonneau_id = "", authority = "ICES",
    authority_stock_id = code, scientific_name = candidate$scientific_name, common_name = name,
    area, region, ocean = "Northeast Atlantic", notes = candidate$notes)
  assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = year,
    terminal_year = year - 1L, estimate_terminal_year = last, assessment_type = "update",
    model_family = family, model_version = version, is_current = year == 2026, is_applied = TRUE,
    framework_year = benchmark, assessment_url = paste0("https://doi.org/10.17895/ices.pub.", report_doi),
    framework_url = framework, data_url = url, model_url = "",
    repository_url = paste0("https://github.com/ices-advice/", year, "_", code, "/tree/", revision),
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste0(origin, ". See data-raw/source_reviews/", stock, ".md."))
  input <- function(type, measure, basis, year, age, value, unit, reference,
                    fleet = "", survey = "", season = "", time = NA_real_, notes = "",
                    source = "official_table", sample_size = NA_real_, region = "") {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex = "", region, season, year,
      year_basis = ifelse(is.na(year), "", if (group == "HAWG") "model_year" else "calendar_year"),
      age, value, unit, sampling_time = time, source_type = source, source_reference = reference,
      transformation = "none", notes, observation_id = "", length_bin = NA, length_bin_lower = NA,
      length_bin_upper = NA, sample_size, age_error = NA, partition = "", weight_bin = NA)
  }
  output <- function(type, measure, year, age, value, unit, reference, season = "", ages = "",
                     low = NA_real_, high = NA_real_, notes = "", source = "official_table",
                     survey = "", fleet = "") {
    data.frame(assessment_id = id, type, measure, fleet, survey, sex = "", region = "", season,
      year, age, age_group = ages, value, se = NA_real_, lwr = low, upr = high, unit,
      source_type = source, source_reference = reference, notes, scenario = "")
  }
  estimate <- function(tag, type, measure, unit, age = NA_integer_, ages = "", years = yr, notes = "") {
    i <- match(years, series("Year"))
    output(type, measure, years, age, series(tag)[i], unit, sag, ages = ages,
      low = series(paste0("Low_", tag))[i], high = series(paste0("High_", tag))[i],
      source = "official_machine_readable",
      notes = trimws(paste(ci, "limits where reported.", notes)))
  }
  assumption <- function(component, setting, value, reference, survey = "") {
    data.frame(assessment_id = id, component, fleet = "", survey, sex = "", region = "",
      season = "", setting, value, source_reference = reference, notes = "")
  }
  list(stocks = stocks, assessments = assessments, lines = lines, panel = panel, paths = paths,
       input = input, output = output, estimate = estimate, series = series, assumption = assumption,
       ref = ref, sag = sag)
}

# Use --write only when adding these stocks to an unpopulated working copy.
pelagic_records <- function(...) {
  records <- list(...)
  names <- c("stocks", "assessments", "assumptions", "inputs", "outputs")
  out <- setNames(lapply(names, function(k) do.call(rbind, lapply(records, "[[", k))), names)
  out$stocks <- unique(out$stocks)
  stopifnot(nrow(out$stocks) == 1, sum(out$assessments$is_current) == 1, all(is.finite(out$outputs$value)))
  for (k in names) {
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
    for (k in names) write.table(out[[k]], file.path("database", paste0(k, ".csv")),
      append = TRUE, row.names = FALSE, col.names = FALSE, na = "", sep = ",", qmethod = "double")
    replace_candidate_register_row(register, i, row, row$candidate_id)
  }
  out
}

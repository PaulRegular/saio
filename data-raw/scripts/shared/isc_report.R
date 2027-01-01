# The ISC catalogue publishes English reports but restricts native model files.
isc_report <- function(stock, yr, version, terminal, manifest_dir, cache, species,
                       name, area, ocean, note, year_basis) {
  id <- paste(stock, yr, sep = "_")
  manifest <- read.csv(file.path("data-raw/provenance", manifest_dir, "sources.csv"))
  path <- file.path("source_cache",cache,manifest$file[1])
  bytes <- readBin(path, "raw", file.size(path))
  stopifnot(digest::digest(bytes, serialize = FALSE, algo = "sha256") == tolower(manifest$sha256[1]))
  pages <- pdftools::pdf_text(bytes)
  numeric_rows <- function(page, expected, ncols) {
    x <- trimws(strsplit(pages[page], "\n")[[1]])
    x <- x[grepl("^[0-9]+ +[0-9]",x)]
    z <- strsplit(gsub("[,%]","",x), "[[:space:]]+")
    stopifnot(all(lengths(z) == ncols))
    z <- do.call(rbind,lapply(z,as.numeric))
    stopifnot(identical(as.integer(z[,1]), expected), !anyNA(z))
    z
  }
  input <- function(type, measure, basis, value, unit, ref, year = NA, age = NA, sex = NA,
                    season = NA, survey = NA, fleet = NA, notes = NA, timing = NA, origin = "official_table") {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex,
      region = area, season, year, year_basis = ifelse(is.na(year),NA,year_basis),
      age, value, unit, sampling_time = timing, source_type = origin, source_reference = ref,
      transformation = NA, notes, observation_id = NA, length_bin = NA,
      length_bin_lower = NA, length_bin_upper = NA, sample_size = NA, age_error = NA,
      partition = NA, weight_bin = NA)
  }
  output <- function(type, measure, value, unit, ref, year, notes, age = NA, sex = NA,
                     season = NA, lwr = NA, upr = NA, group = NA, survey = NA) {
    data.frame(assessment_id = id, type, measure, fleet = NA, survey, sex, region = area, season,
      year, age, age_group = group, value, se = NA, lwr, upr, unit, source_type = "official_table",
      source_reference = ref, notes, scenario = "base")
  }
  setting <- function(component, setting, value, ref, notes = NA, fleet = NA, survey = NA) {
    data.frame(assessment_id = id, component, fleet, survey, sex = NA, region = area,
      season = NA, setting, value, source_reference = ref, notes)
  }
  assemble <- function(assumptions, inputs, outputs, notes) {
    stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "ISC",
      authority_stock_id = NA, scientific_name = species, common_name = name,
      area, region = "North Pacific", ocean, notes = note)
    assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = yr,
      terminal_year = terminal, estimate_terminal_year = terminal, assessment_type = "Benchmark",
      model_family = "Stock Synthesis", model_version = version, is_current = TRUE, is_applied = TRUE,
      framework_year = NA, assessment_url = manifest$url[1], framework_url = NA,
      data_url = NA, model_url = NA, repository_url = NA, assumptions_status = "partial",
      inputs_status = "partial", outputs_status = "partial", notes)
    records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                    inputs = inputs, outputs = outputs)
    if ("--write" %in% commandArgs(TRUE)) {
      stopifnot(!stock %in% read.csv("database/stocks.csv")$stock_id,
                !id %in% read.csv("database/assessments.csv")$assessment_id)
      for (nm in names(records)) {
        path <- file.path("database", paste0(nm, ".csv"))
        stopifnot(identical(names(records[[nm]]), names(read.csv(text = readLines(path, n = 1L)))))
      }
      for (nm in names(records)) write.table(records[[nm]], file.path("database", paste0(nm, ".csv")),
        sep = ",", qmethod = "double", row.names = FALSE, col.names = FALSE, na = "", append = TRUE)
    }
    records
  }
  list(table = numeric_rows, input = input, output = output, setting = setting, assemble = assemble,
       words = function() pdftools::pdf_data(bytes), pages = pages)
}

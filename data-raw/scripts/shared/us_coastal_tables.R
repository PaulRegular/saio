# Read the dated state and interstate assessment tables without inferring missing cells.
coastal_tables <- function(stock, family, terminal, cache, framework = NA, version = NA,
                           kind = "Update", region = "US Atlantic coast") {
  candidates <- read.csv("database/candidates.csv", colClasses = "character")
  s <- candidates[candidates$candidate_unit_id %in% stock, ]
  stopifnot(nrow(s) == 1)
  yr <- as.integer(s$inventory_assessment_year)
  id <- paste(stock, yr, sep = "_")
  manifest <- read.csv(file.path("data-raw/provenance", if (startsWith(cache, "shared/")) cache else basename(cache), "sources.csv"))
  pdf <- file.path("source_cache", cache, manifest$file[1])
  bytes <- readBin(pdf, "raw", file.size(pdf))
  stopifnot(identical(digest::digest(bytes, serialize = FALSE, algo = "sha256"), manifest$sha256[1]),
            file.size(pdf) == manifest$bytes[1], manifest$url[1] == s$detailed_source_url)
  pages <- pdftools::pdf_text(bytes)

  table <- function(page, years, width) {
    text <- unlist(strsplit(pages[page], "\n"))
    x <- trimws(text)
    x <- gsub("[,%]", "", x[grepl("^(19|20)[0-9]{2} +[0123456789.-]", x)])
    v <- strsplit(x, "[[:space:]]+")
    # Table 3.1 omits the landing CV when Gulf landings were zero.
    if (stock == "fwc_common_snook_gulf" && identical(as.numeric(page), 58)) {
      missing <- which(vapply(v, function(x) x[1] == "2010", logical(1)))
      stopifnot(length(missing) == 1, length(v[[missing]]) == 8, v[[missing]][2] == "0")
      v[[missing]] <- append(v[[missing]], NA_character_, after = 2)
    }
    v <- v[vapply(v, function(row) as.numeric(row[1]) %in% years, logical(1))]
    if (any(lengths(v) != width)) stop("Check page ", page[1], " rows: ",
      paste(vapply(v[lengths(v) != width], paste, character(1), collapse = " "), collapse = " / "))
    m <- do.call(rbind, lapply(v, function(row) as.numeric(replace(row, row == "NA", NA))))
    stopifnot(!is.null(m), identical(as.integer(m[,1]), as.integer(years)))
    m
  }

  # Use horizontal positions for catches or survey years with blank columns.
  sparse <- function(page, years, centers) {
    lines <- strsplit(pages[page], "\n")[[1]]
    lines <- lines[grepl("^ *(19|20)[0-9]{2} +", lines)]
    stopifnot(identical(as.integer(substr(trimws(lines), 1, 4)), as.integer(years)))
    cells <- function(line) {
      pos <- gregexpr("[0-9.]+", line)[[1]]
      mid <- (pos + (attr(pos, "match.length") - 1) / 2)[-1]
      dist <- abs(outer(mid, centers, "-"))
      col <- max.col(-dist, ties.method = "first")
      if (anyDuplicated(col) || max(apply(dist, 1, min)) > 4) stop(line)
      z <- rep(NA_real_, length(centers))
      z[col] <- as.numeric(regmatches(line, list(pos))[[1]][-1])
      z
    }
    t(vapply(lines, cells, numeric(length(centers))))
  }
  input <- function(type, measure, basis, value, unit, ref, year = NA, age = NA, survey = NA,
                    fleet = NA, notes = NA, sex = NA, timing = NA, change = NA,
                    origin = "official_table", obs = NA, size = NA, bin = NA) {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex,
      region = s$assessment_area, season = NA, year,
      year_basis = ifelse(is.na(year), NA, if (s$organization == "ASMFC") "model_year" else "calendar_year"),
      age, value, unit, sampling_time = timing, source_type = origin, source_reference = ref,
      transformation = change, notes, observation_id = obs, length_bin = bin,
      length_bin_lower = NA, length_bin_upper = NA, sample_size = size, age_error = NA,
      partition = NA, weight_bin = NA)
  }
  output <- function(type, measure, value, unit, ref, year, age = NA, notes = NA, sex = NA,
                     se = NA, lwr = NA, upr = NA, scenario = "base", group = NA, fleet = NA) {
    data.frame(assessment_id = id, type, measure, fleet, survey = NA, sex,
      region = s$assessment_area, season = NA, year, age, age_group = group,
      value, se, lwr, upr, unit, source_type = "official_table", source_reference = ref,
      notes, scenario)
  }
  setting <- function(component, setting, value, ref, notes = NA, fleet = NA, survey = NA) {
    data.frame(assessment_id = id, component, fleet, survey, sex = NA, region = s$assessment_area,
      season = NA, setting, value, source_reference = ref, notes)
  }
  assemble <- function(assumptions, inputs, outputs, notes) {
    stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = s$organization,
      authority_stock_id = NA, scientific_name = s$scientific_name, common_name = s$stock_name,
      area = s$assessment_area, region, ocean = "Northwest Atlantic", notes = s$notes)
    assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = yr,
      terminal_year = terminal, estimate_terminal_year = terminal, assessment_type = kind,
      model_family = family, model_version = version, is_current = TRUE, is_applied = TRUE,
      framework_year = framework, assessment_url = s$detailed_source_url, framework_url = NA,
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
  list(pages = pages, words = function() pdftools::pdf_data(bytes), table = table, sparse = sparse, input = input, output = output,
       setting = setting, assemble = assemble)
}

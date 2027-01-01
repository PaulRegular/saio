# ICES WGWIDE 2026 chapters 7 and 8. Run the stock script from the repository root.
import_wgwide <- function(mac) {
  code <- if (mac) "mac.27.nea" else "hom.27.2a3a4a5b6a7a-ce-k8"
  stock_id <- if (mac) "ices_mac_27_nea" else "ices_western_horse_mackerel_ne_atlantic"
  assessment_id <- paste0(stock_id, "_2026")
  register_path <- "database/candidates.csv"
  register <- read.csv(register_path, colClasses = "character", na.strings = "", check.names = FALSE)
  candidate_id <- paste0("ICES:", code)
  row <- which(register$candidate_id == candidate_id)
  candidate <- register[row, ]
  species <- if (mac) "Scomber scombrus" else "Trachurus trachurus"
  stopifnot(length(row) == 1L, candidate$candidate_unit_id == stock_id,
            candidate$official_stock_id == code, candidate$scientific_name == species,
            candidate$organization == "ICES", candidate$screening_status == "screened",
            is.na(candidate$matched_stock_id) || candidate$matched_stock_id == stock_id,
            candidate$review_date == "2026-12-31", candidate$inventory_assessment_year == "2026")
  candidate$matched_stock_id <- stock_id
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"

  cache <- file.path("source_cache", stock_id, assessment_id)
  manifest <- read.csv(file.path("data-raw/provenance", assessment_id, "sources.csv"))
  stopifnot(identical(manifest$file, c("wgwide_2026.pdf", "sag_2026.xml")),
            manifest$url[1] == candidate$detailed_source_url)
  for (i in seq_len(nrow(manifest))) {
    path <- file.path(cache, manifest$file[i])
    stopifnot(file.size(path) == manifest$bytes[i],
              digest::digest(readBin(path, "raw", file.size(path)), algo = "sha256",
                             serialize = FALSE) == manifest$sha256[i])
  }
  key <- if (mac) 25875 else 25892
  fages <- if (mac) "4-8" else "1-10"
  ages <- if (mac) 2:12 else 0:15
  years <- if (mac) 1998:2025 else 1982:2025
  revision <- if (mac) "708b4fcd2e7b5a14206beec1806015a7fbecbfda" else "50ff1aa752062f097cc70a5ae47bb8b8ca5da517"
  stocks <- data.frame(stock_id, charbonneau_id = "", authority = "ICES", authority_stock_id = code,
    scientific_name = species, common_name = if (mac) "Mackerel" else "Horse mackerel",
    area = if (mac) "ICES 1-8, 14, 9.a, 12.a-b" else "ICES 8, 2.a, 3.a, 4.a, 5.b, 6.a, 7.a-c and 7.e-k",
    region = "Northeast Atlantic and adjacent waters", ocean = "Northeast Atlantic",
    notes = candidate$notes)
  assessments <- data.frame(assessment_id, stock_id, assessment_year = 2026, terminal_year = 2025,
    estimate_terminal_year = if (mac) 2026 else 2025, assessment_type = "update",
    model_family = if (mac) "SAM" else "Stock Synthesis",
    model_version = if (mac) "2025 benchmark configuration" else "SS3 3.30.25.0",
    is_current = TRUE, is_applied = TRUE, framework_year = if (mac) 2025 else 2024,
    assessment_url = "https://doi.org/10.17895/ices.pub.33882730.v1", framework_url = "",
    data_url = manifest$url[2], model_url = "",
    repository_url = paste0("https://github.com/ices-advice/2026_", code, "/tree/", revision),
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste0("ICES WGWIDE 2026 chapter ", if (mac) 8 else 7, " and SAG ", key,
                   ". See data-raw/source_reviews/", stock_id, ".md."))

  report <- pdftools::pdf_text(file.path(cache, manifest$file[1]))
  lines <- trimws(gsub("[[:space:]]+", " ", unlist(strsplit(report, "\n", fixed = TRUE))))
  lines <- lines[nzchar(lines)]
  block <- function(from, to) {
    find <- function(label) {
      i <- which(startsWith(lines, paste("Table", label)) & !grepl("cont.", lines, fixed = TRUE))
      stopifnot(length(i) == 1L)
      i
    }
    lines[(find(from) + 1L):(find(to) - 1L)]
  }
  # In chapter 8 years are in columns and some panels span two pages.
  panels <- function(from, to, yr = years) {
    b <- block(from, to)
    x <- do.call(cbind, lapply(grep("^age [12][0-9]{3} ", b), function(i) {
      z <- b[(i + 1L):length(b)]
      z <- z[grepl("^[0-9]+ ", z)][seq_along(ages)]
      m <- as.matrix(read.table(text = z))
      stopifnot(all(m[, 1] == ages))
      v <- m[, -1, drop = FALSE]
      colnames(v) <- strsplit(b[i], " ", fixed = TRUE)[[1]][-1]
      v
    }))
    stopifnot(identical(as.integer(colnames(x)), yr), all(is.finite(x)), all(x >= 0))
    as.vector(x)
  }
  annual <- function(x, yr, n) {
    b <- x[grepl("^[12][0-9]{3} ", x)]
    m <- as.matrix(read.table(text = gsub("*e", "e", b, fixed = TRUE), na.strings = "-"))
    stopifnot(ncol(m) == n + 1L, identical(as.integer(m[, 1]), yr))
    m[, -1, drop = FALSE]
  }
  schedule <- function(from, to, prefix) {
    x <- block(from, to)
    v <- scan(text = substring(x[startsWith(x, prefix)], nchar(prefix) + 1L), quiet = TRUE)
    stopifnot(length(v) == length(ages))
    v
  }
  ref <- function(t) paste("ICES WGWIDE 2026 Table", t)
  sag <- paste("ICES SAG", key)
  input <- function(type, measure, basis, year, age, value, unit, source_reference,
                    fleet = "", survey = "", sampling_time = NA_real_, notes = "") {
    data.frame(assessment_id, type, measure, basis, fleet, survey, sex = "", region = "",
      season = "", year, year_basis = ifelse(is.na(year), "", "calendar_year"), age, value, unit,
      sampling_time, source_type = "official_table", source_reference, transformation = "none",
      notes, observation_id = "", length_bin = NA, length_bin_lower = NA, length_bin_upper = NA,
      sample_size = NA, age_error = NA, partition = "", weight_bin = NA)
  }
  output <- function(type, measure, year, age, value, unit, source_reference,
                     lwr = NA_real_, upr = NA_real_, age_group = "", notes = "") {
    data.frame(assessment_id, type, measure, fleet = "", survey = "", sex = "", region = "",
      season = "", year, age, age_group, value, se = NA_real_, lwr, upr, unit,
      source_type = "official_table", source_reference, notes, scenario = "")
  }
  xml <- xml2::read_xml(file.path(cache, manifest$file[2]))
  get_text <- function(tag) xml2::xml_text(xml2::xml_find_first(xml, paste0("//", tag)))
  stopifnot(get_text("StockCode") == code, get_text("AssessmentYear") == "2026",
            get_text("Purpose") == "Advice", get_text("Fage") == fages,
            get_text("RecruitmentAge") == min(ages), get_text("ConfidenceIntervalDefinition") == "95%")
  data <- xml2::xml_find_all(xml, "//Fish_Data")
  series <- function(name) as.numeric(xml2::xml_text(xml2::xml_find_first(data, name)))
  year <- as.integer(series("Year"))
  stopifnot(identical(year, c(years, 2026L)))
  summary_rows <- function(field, type, measure, unit, age = NA_integer_, group = "", terminal = 2025L) {
    i <- year <= terminal
    output(type, measure, year[i], age, series(field)[i], unit, sag, series(paste0("Low_", field))[i],
           series(paste0("High_", field))[i], group, "ICES advice series. 95% limits where reported.")
  }
  annual_outputs <- rbind(
    summary_rows("Recruitment", "recruitment", "recruitment", "thousand fish", min(ages),
                 terminal = if (mac) 2026L else 2025L),
    summary_rows("StockSize", "biomass", "SSB", "t"),
    summary_rows("TBiomass", "biomass", "total_biomass", "t"),
    summary_rows("FishingPressure", "mortality", "Fbar", "yr-1", group = fages))
  catch <- input("catch", "catch_biomass", "biomass", years, NA_integer_, series("Catches")[year <= 2025],
    "t", sag, fleet = "Total", notes = if (mac) "Excludes ages 0 and 1." else "Assessment catch.")
  grid <- rep(years, each = length(ages))
  yy <- rep(ages, length(years))
  plus <- paste("Last age is", paste0(max(ages), "+."))
  assumption <- function(component, setting, value, source = if (mac) "8.7.1" else "7.7.1") {
    data.frame(assessment_id, component, fleet = "", survey = "", sex = "", region = "",
      season = "", setting, value, source_reference = paste("ICES WGWIDE 2026 section", source), notes = "")
  }
  if (mac) {
    survey <- block("8.7.1.8.", "8.7.2.1.")
    ids <- grep("^[$]", survey)
    stopifnot(length(ids) == 4L)
    index <- function(i, name, yr, age, time) {
      end <- c(ids[-1L], length(survey) + 1L)[i] - 1L
      b <- survey[ids[i]:end]
      stopifnot(grepl(name, b[1], fixed = TRUE), paste("[1]", time, time) %in% b)
      values <- annual(b, yr, length(age))
      input("index", if (i == 1) "spawning_output_index" else "numbers_at_age",
            if (i == 1) "biomass" else "numbers", rep(yr, each = length(age)), rep(age, length(yr)),
            as.vector(t(values)), if (i == 1) "t" else "native survey index",
            ref("8.7.1.8"), survey = name, sampling_time = time,
            notes = if (i == 1) "Egg survey SSB index used by SAM." else
              "Unscaled printed abundance index. The table does not specify a unit multiplier.")
    }
    inputs <- rbind(catch,
      input("catch", "numbers_at_age", "numbers", grid, yy, panels("8.7.1.1.", "8.7.1.2."),
            "thousand fish", ref("8.7.1.1"), fleet = "Total", notes = plus),
      input("catch_weight", "weight_at_age", "kg_per_fish", grid, yy,
            panels("8.7.1.2.", "8.7.1.3."), "kg/fish", ref("8.7.1.2"), fleet = "Total"),
      input("weight", "weight_at_age", "kg_per_fish", grid, yy,
            panels("8.7.1.3.", "8.7.1.4."), "kg/fish", ref("8.7.1.3"), notes = "At spawning."),
      input("M", "natural_mortality_at_age", "per_year", NA_integer_, ages,
            schedule("8.7.1.4.", "8.7.1.5.", "All years "), "yr-1", ref("8.7.1.4")),
      input("maturity", "maturity_at_age", "proportion", NA_integer_, ages,
            schedule("8.7.1.5.", "8.7.1.6.", "All years "), "proportion", ref("8.7.1.5")),
      input("biology", "fraction_F_before_spawning", "proportion", grid, yy,
            panels("8.7.1.6.", "8.7.1.7."), "proportion", ref("8.7.1.6")),
      input("biology", "fraction_M_before_spawning", "proportion", grid, yy,
            panels("8.7.1.7.", "8.7.1.8."), "proportion", ref("8.7.1.7")),
      index(1L, "Egg-survey", seq.int(1998L, 2025L, 3L), NA_integer_, 0),
      index(2L, "IESSNS", c(2010L, 2012:2026), 3:11, 0.665),
      index(3L, "tagAsIndex", 2013:2024, 2:11, 0.5),
      index(4L, "rec-IESSNS", 2018:2026, 2L, 0.665))
    outputs <- rbind(annual_outputs,
      output("population", "numbers_at_age", rep(1998:2026, each = 11), rep(ages, 29),
             panels("8.7.3.2.", "8.7.3.3.", 1998:2026), "thousand fish", ref("8.7.3.2"), notes = plus),
      output("mortality", "fishing_mortality_at_age", grid, yy,
             panels("8.7.3.3.", "8.8.1.1."), "yr-1", ref("8.7.3.3"), notes = plus))
    assumptions <- rbind(
      assumption("population", "structure", "Annual SAM, ages 2-12+, process error on numbers at ages 3-11."),
      assumption("F", "process", "Random walk by age."),
      assumption("F", "Fbar_ages", fages, "8.7.3"),
      assumption("recruitment", "process", "Random walk at age 2."),
      assumption("catch", "weighting", "Strong downweighting of 1998 and 1999 catches."),
      assumption("index", "tags", "Steel releases 1998-2004 and recaptures, separate RFID abundance indices 2013-2024."),
      assumption("biology", "spawning", "Stock weights at spawning, age-specific maturity and M, year and age specific fractions of F and M before spawning."))
  } else {
    wide <- function(from, to) as.vector(t(annual(block(from, to), years, length(ages))))
    rec <- annual(block("0.2.", "0.3."), 2003:2025, 2L)
    acoustic <- annual(block("0.3.", "7.4.4.1."), 2011:2025, 2L)
    eggs <- annual(block("7.4.1.1 Western", "0.1."), seq.int(1992L, 2025L, 3L), 2L)
    cpue <- annual(block("7.4.4.1.", "7.4.4.2."), 2017:2025, 3L)
    stopifnot(all(is.na(acoustic[10, ])), all(is.na(cpue[7:8, ])))
    inputs <- rbind(catch,
      input("catch", "numbers_at_age", "numbers", grid, yy, wide("7.3.4.1.", "7.3.4.2."),
            "thousand fish", ref("7.3.4.1"), fleet = "Total", notes = plus),
      input("M", "natural_mortality_at_age", "per_year", NA_integer_, ages,
            schedule("7.5.2.1.", "7.7.3.1.", "M "), "yr-1", ref("7.5.2.1")),
      input("maturity", "maturity_at_age", "proportion", NA_integer_, ages,
            schedule("7.5.1.1.", "7.5.2.1.", "Prop. "), "proportion", ref("7.5.1.1")),
      input("index", "numbers_at_age", "numbers", 2003:2025, 0, rec[, 1], "thousand fish",
            ref("0.2"), survey = "Recruitment"),
      input("index", "numbers_at_age_cv", "relative_scale", 2003:2025, 0, rec[, 2], "ratio",
            ref("0.2"), survey = "Recruitment"),
      input("index", "relative_biomass_index", "biomass", c(2011:2019, 2021:2025), NA_integer_,
            acoustic[-10, 1], "t", ref("0.3"), survey = "Spring acoustics"),
      input("index", "biomass_index_cv", "relative_scale", c(2011:2019, 2021:2025), NA_integer_,
            acoustic[-10, 2], "ratio", ref("0.3"), survey = "Spring acoustics"),
      input("index", "total_egg_production", "egg_count", seq(1992, 2025, 3), NA_integer_,
            eggs[, 1], "eggs", ref("7.4.1.1"), survey = "MEGS"),
      input("index", "index_sd", "native_scale", seq(1992, 2025, 3), NA_integer_,
            eggs[, 2], "eggs", ref("7.4.1.1"), survey = "MEGS"),
      input("index", "relative_biomass_index", "index_scale", c(2017:2022, 2025), NA_integer_,
            cpue[-(7:8), 2], "standardized CPUE", ref("7.4.4.1"), survey = "PFA",
            notes = "Weekly tonnes with haul count offset. Bycatch-only years excluded."))
    outputs <- rbind(annual_outputs,
      output("population", "numbers_at_age", grid, yy,
             wide("7.7.3.1.", "7.7.3.2."), "thousand fish", ref("7.7.3.1"), notes = plus),
      output("mortality", "fishing_mortality_at_age", grid, yy,
             wide("7.7.3.2.", "7.7.3.3."), "yr-1", ref("7.7.3.2"), notes = plus))
    assumptions <- rbind(
      assumption("population", "structure", "Annual SS3, one fleet, sex and area. Ages 0-15+."),
      assumption("F", "Fbar_ages", fages, "7.7.3"),
      assumption("recruitment", "relationship", "Beverton-Holt, steepness fixed at 0.75."),
      assumption("biology", "fixed_parameters", "Natural mortality and maturity by age."),
      assumption("biology", "stock_weight", "Stock weights assumed equal to catch weights.", "7.3.5"),
      assumption("catch", "selectivity", "Age random walk, constant from age 11. Correlated annual and age deviations."),
      assumption("index", "selectivity", "CPUE mirrors the commercial fleet, acoustic index fully selects all ages."))
  }
  records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                  inputs = inputs, outputs = outputs)
  stopifnot(all(is.finite(inputs$value)), all(is.finite(outputs$value)))
  for (name in names(records)) {
    header <- names(read.csv(text = readLines(file.path("database", paste0(name, ".csv")), n = 1L)))
    stopifnot(identical(names(records[[name]]), header))
  }
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
    source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
    stocks_db <- read.csv("database/stocks.csv")
    stopifnot(register$match_status[row] == "new", register$import_status[row] == "not_started",
              !stock_id %in% stocks_db$stock_id, !code %in% stocks_db$authority_stock_id,
              !assessment_id %in% read.csv("database/assessments.csv")$assessment_id)
    for (name in names(records)) {
      write.table(records[[name]], file.path("database", paste0(name, ".csv")),
                  sep = ",", append = TRUE, row.names = FALSE, col.names = FALSE,
                  qmethod = "double", na = "", eol = "\n")
    }
    replace_candidate_register_row(register_path, row, candidate, candidate_id)
  }
  message(assessment_id, " prepared ", nrow(inputs), " inputs, ", nrow(outputs),
          " outputs and ", nrow(assumptions), " assumptions.")
  invisible(c(records, list(candidates = candidate)))
}

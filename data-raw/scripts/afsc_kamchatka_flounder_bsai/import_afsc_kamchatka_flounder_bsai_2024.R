# Run from the SAIO root. Inspection is read-only. Use --write only for a first import.
import_kamchatka <- function() {
  stock_id <- "afsc_kamchatka_flounder_bsai"
  assessment_id <- paste0(stock_id, "_2024")
  candidate_id <- "NOAA:10002"
  collection <- "noaa_flatfish_screening_20261029"
  manifest <- read.csv(file.path("data-raw/provenance", collection, "sources.csv"))
  doc <- subset(manifest, file == "BSAI_Kamchatka_2024_SAFE.pdf")
  path <- file.path("source_cache/shared", collection, doc$file)
  bytes <- readBin(path, "raw", n = file.size(path))
  stopifnot(nrow(doc) == 1, length(bytes) == doc$bytes,
            digest::digest(bytes, "sha256", serialize = FALSE) == tolower(doc$sha256))
  report <- suppressMessages(pdftools::pdf_text(bytes))
  years <- 1991:2024
  ages <- 2:25
  stocks <- data.frame(
    stock_id, charbonneau_id = "", authority = "NOAA-AFSC", authority_stock_id = "10002",
    scientific_name = "Atheresthes evermanni", common_name = "Kamchatka flounder",
    area = "Bering Sea and Aleutian Islands", region = "Alaska", ocean = "Northeast Pacific",
    notes = paste("BSAI SAFE scientific name. Stock SMART 10002 lists Reinhardtius evermanni.",
      "Separate from arrowtooth flounder. RAM cross-reference KMFLOUNBSAI."))
  assessments <- data.frame(
    assessment_id, stock_id, assessment_year = 2024L, terminal_year = 2024L, estimate_terminal_year = 2024L,
    assessment_type = "update", model_family = "Statistical catch at age", model_version = "16.0b",
    is_current = TRUE, is_applied = TRUE, framework_year = NA_integer_,
    assessment_url = doc$url, framework_url = "", data_url = "", model_url = "", repository_url = "",
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste("December 2024 full assessment. The 2026 harvest projection used the 2024 assessment.",
      "Sparse survey age compositions. Fishery observations are catch biomass and lengths.",
      "See data-raw/source_reviews/afsc_kamchatka_flounder_bsai.md."))

  lines <- function(page) unlist(strsplit(report[page], "\n", fixed = TRUE))
  rows <- function(page) grep("^ *(19|20)[0-9]{2} ", lines(page), value = TRUE)
  fields <- function(x) strsplit(trimws(gsub(",", "", x)), " +")
  annual <- function(page, expected = years, columns = identity) {
    z <- do.call(rbind, lapply(fields(rows(page)), function(v) {
      if (!as.integer(v[1]) %in% expected) return(NULL)
      v[v == "-"] <- NA
      c(as.numeric(v[1]), as.numeric(columns(v)))
    }))
    stopifnot(identical(as.integer(z[, 1]), expected))
    z[, -1, drop = FALSE]
  }
  ref <- function(table) paste0("BSAI SAFE 2024 Table 7-", table)
  input <- function(type, measure, basis, value, unit, reference, notes,
                    year = years, age = NA_integer_, fleet = "", survey = "",
                    sex = "", id = "", sample_size = NA_real_,
                    source = "official_table", transformation = "none") {
    data.frame(assessment_id, type, measure, basis, fleet, survey, sex,
      region = "", season = "", year, year_basis = ifelse(is.na(year), "", "calendar_year"),
      age, value, unit, sampling_time = NA_real_, source_type = source,
      source_reference = reference, transformation, notes, observation_id = id,
      length_bin = NA_real_, length_bin_lower = NA_real_, length_bin_upper = NA_real_,
      sample_size, age_error = NA_integer_, partition = NA_integer_, weight_bin = NA_real_)
  }

  # Keep the species-specific catch column, and separate measured lengths from composition weights.
  catch <- annual(24:25, columns = function(x) x[3])[, 1]
  lens <- annual(26, c(2008:2011, 2018:2024))
  stopifnot(all(lens[, 2] + lens[, 3] == lens[, 4]))
  bio <- annual(27)
  surveys <- c("EBS_shelf", "EBS_slope", "Aleutian_Islands")
  indices <- lapply(seq_along(surveys), function(i) {
    value <- bio[, i * 2]
    cv <- bio[, i * 2 + 1]
    ok <- !is.na(value)
    stopifnot(identical(ok, !is.na(cv)))
    rbind(input("index", "total_biomass", "biomass", value[ok], "t", ref(3),
        "Bottom trawl survey. No explicit within-year fraction.", years[ok], survey = surveys[i]),
      input("index", "biomass_index_cv", "relative_scale", cv[ok], "ratio", ref(3),
        "Survey biomass CV.", years[ok], survey = surveys[i]))
  })
  maturity <- read.table(text = grep("^ *[0-9]{1,2} +[01][.]", lines(28), value = TRUE))
  stopifnot(identical(maturity[[1]], ages))
  biology <- function(sex, Linf, k, t0, a, b) {
    cm <- Linf * (1 - exp(-k * (ages - t0)))
    rbind(
      input("weight", "weight_at_age", "g_per_fish", a * cm^b, "g", "BSAI SAFE 2024 p. 7",
        "Weight at mean length for integer ages. Model vector and within-age offsets unavailable.",
        NA_integer_, ages, sex = sex, source = "reconstructed_source_input",
        transformation = "Sex-specific von Bertalanffy length in cm and allometric weight in grams."),
      input("M", "natural_mortality_at_age", "per_year", 0.11, "yr-1", "BSAI SAFE 2024 p. 7",
        "Fixed for both sexes.", NA_integer_, ages, sex = sex,
        source = "official_document", transformation = "Expand constant over model ages and sexes."))
  }
  inputs <- rbind(
    input("catch", "catch_biomass", "biomass", catch, "t", ref(1),
      ifelse(years < 2011, "Apportioned catch. Kamchatka column takes precedence over caption.",
        ifelse(years == 2024, "Preliminary extrapolated full-year catch.", "Catch Accounting System.")),
      fleet = "Fishery"),
    input("catch", "composition_sample_count", "numbers", c(lens[, 2], lens[, 3]), "fish", ref(2),
      "Fish measured for length. Model inclusion of 2024 lengths conflicts between pp. 5 and 6.",
      year = rep(lens[, 1], 2), fleet = "Fishery", sex = rep(c("male", "female"), each = nrow(lens))),
    do.call(rbind, indices),
    input("maturity", "maturity_at_age", "proportion", maturity[[2]], "proportion", ref(4),
      "Female maturity from Stark (2011).", NA_integer_, ages, sex = "female"),
    biology("female", 79.60, 0.098, -0.802, 0.003185, 3.28894),
    biology("male", 60.73, 0.149, -0.452, 0.003912, 3.22351))

  # Figure 7-10. Bar heights are proportions of a common survey-year total.
  image <- suppressMessages(pdftools::pdf_render_page(bytes, page = 52L, dpi = 460L))
  bars <- function(year, x0, xend, baseline, slope = FALSE) {
    age <- if (slope) 2:40 else 2:60
    survey <- surveys[if (slope) 2 else 3]
    x <- round(x0 + age * (xend - x0) / max(age))
    y <- baseline + if (slope) -880:540 else -430:220
    scale <- if (slope) 7640 else 4010
    height <- function(offset) {
      z <- image[1:3, x + offset, y]
      rb <- matrix(as.numeric(z[1,,]) - as.numeric(z[3,,]), nrow = length(x))
      c(rowSums(rb > 100), rowSums(rb < -100)) / scale
    }
    h <- height(0)
    stopifnot(abs(sum(h) - 1) < 0.006,
              max(abs(h - height(-1)), abs(h - height(1))) < 0.003)
    input("index", "proportion_at_age", "proportion_numbers", round(h, 4), "proportion",
      "BSAI SAFE 2024 Figure 7-10 p. 52, sample weight p. 9",
      "Approximate unpooled ages 2 onward. Zero means no resolved bar. Nominal multinomial N.",
      year, age, survey = survey, sex = rep(c("female", "male"), each = length(age)),
      id = paste(survey, year, sep = "_"), sample_size = 200, source = "digitized",
      transformation = "460 dpi red/blue center heights divided by y-axis scale. No renormalization.")
  }
  inputs <- rbind(inputs,
    bars(2002, 620, 1094, 3716, TRUE), bars(2012, 1178, 1652, 3716, TRUE),
    bars(2010, 599, 1113, 1282), bars(2016, 1716, 2230, 1282),
    bars(2018, 599, 1113, 2047), bars(2022, 1156, 1670, 2047))

  output <- function(type, measure, value, unit, reference, notes,
                     year = years, age = NA_integer_, group = "", sex = "",
                     lwr = NA_real_, upr = NA_real_, se = NA_real_,
                     fleet = "", survey = "", scenario = "") {
    data.frame(assessment_id, type, measure, fleet, survey, sex, region = "", season = "",
      year, age, age_group = group, value, se, lwr, upr, unit,
      source_type = "official_table", source_reference = reference, notes, scenario)
  }
  # Table 7-6 and 7-8 have a shorter 2022 comparison on the left.
  series <- annual(31, columns = function(x) tail(x, 7))
  f <- annual(34, columns = function(x) tail(x, 2))
  female <- annual(32, columns = function(x) x[-1])
  male <- annual(33, columns = function(x) x[-1])
  stopifnot(ncol(female) == length(ages), ncol(male) == length(ages),
            max(abs(series[, 5] / 1000 - female[, 1] - male[, 1])) <= 1)
  abundance <- function(x, sex) {
    output("population", "numbers_at_age", as.vector(t(x)), "million fish", ref(7),
      "Rounded whole millions. Final column age 25+.", rep(years, each = length(ages)), ages,
      sex = sex)
  }
  outputs <- rbind(
    abundance(female, "female"), abundance(male, "male"),
    output("biomass", "total_biomass", series[, 1], "t", ref(6), "Biomass ages 2+.", group = "2+"),
    output("biomass", "SSB", series[, 2], "t", ref(6),
      "Female SSB with reported lower and upper bounds.", sex = "female",
      lwr = series[, 3], upr = series[, 4]),
    output("recruitment", "recruitment", series[, 5], "thousand fish", ref(6),
      "2024 run. Scale checked against Table 7-7 age two. Reported lower and upper bounds.",
      age = 2L, lwr = series[, 6], upr = series[, 7]),
    output("mortality", "apical_F", f[, 1], "yr-1", ref(8), "Fishing mortality at full selection."),
    output("mortality", "exploitation_rate", f[, 2], "ratio", ref(8), "Annual exploitation."))

  # Keep the seven projected scenarios distinct from historical estimates.
  future <- rep(2025:2036, 7)
  projection <- annual(35:37, future)
  project <- function(type, measure, unit, j) {
    output(type, measure, projection[, j], unit, ref(9), "December 2024 projection.", future,
      sex = if (j == 2) "female" else "", scenario = rep(paste("Scenario", 1:7), each = 12))
  }
  outputs <- rbind(outputs,
    project("biomass", "projected_SSB", "t", 2),
    project("biomass", "projected_total_biomass", "t", 3),
    project("mortality", "projected_F", "yr-1", 4),
    project("catch", "projected_catch", "t", 5),
    project("management", "projected_OFL", "t", 6),
    project("management", "projected_ABC", "t", 7))

  estimates <- grep("^ *(q[13]|fish_sel|ShelfSrv|SlopeSrv|AISrv|log_avg_fmort|fmort_dev|mean_log_rec|rec_dev)",
                    lines(29:30), value = TRUE)
  parameter <- function(x) {
    key <- x[1]
    year <- age <- NA_integer_
    if (key %in% c("fmort_dev", "rec_dev")) {
      if (startsWith(x[2], "age-")) {
        age <- as.integer(sub("age-", "", x[2]))
        year <- 1991L
      } else year <- as.integer(x[2])
    }
    sex <- if (grepl("_m", key)) "male" else if (grepl("_f[12]?$", key)) "female" else ""
    survey <- if (grepl("^q1|^Shelf", key)) surveys[1] else if (grepl("^Slope", key)) surveys[2] else
      if (grepl("^q3|^AI", key)) surveys[3] else ""
    unit <- if (startsWith(key, "q")) "ratio" else if (grepl("sel50", key)) "year" else
      if (grepl("slope", key)) "yr-1" else "log scale"
    pair <- as.numeric(tail(x, 2))
    q <- startsWith(key, "q")
    output(if (q) "catchability" else "parameter", if (q) "q" else key, pair[1], unit,
      ref(5), paste(key, "2024 column and reported std.dev."),
      year, age, sex = sex, se = pair[2], survey = survey,
      fleet = if (startsWith(key, "fish") || grepl("fmort", key)) "Fishery" else "")
  }
  outputs <- rbind(outputs, do.call(rbind, lapply(fields(estimates), parameter)))

  assumption <- function(component, setting, value, reference = "BSAI SAFE 2024 pp. 7-11",
                         fleet = "", survey = "", notes = "") {
    data.frame(assessment_id, component, fleet, survey, sex = "", region = "", season = "",
               setting, value, source_reference = reference, notes)
  }
  assumptions <- rbind(
    assumption("structure", "model", "ADMB 16.0b, annual, 1991-2024. Two sexes, ages 2-25+."),
    assumption("N", "model", "Annual survival exp(-F-M). Accumulating age 25 plus group."),
    assumption("recruitment", "model",
      "Estimated log mean and normal deviations. 1991 deviations by age around an M-decayed initial state, 1992-2024 age-2 deviations."),
    assumption("M", "model", "Fixed at 0.11 per year for both sexes. Profiled in 2016."),
    assumption("biology", "growth",
      "Female Linf 79.60 cm, k 0.098, t0 -0.802. Male Linf 60.73 cm, k 0.149, t0 -0.452."),
    assumption("biology", "length_weight",
      "W in grams for L in cm. Female 0.003185 L^3.28894. Male 0.003912 L^3.22351."),
    assumption("biology", "age_length", "Sex-specific transition matrices from 2022. Normal, CV 0.08 at all ages."),
    assumption("biology", "maturity", "Female maturity from Stark (2011).", ref(4)),
    assumption("F", "model", "Estimated log average F plus annual deviations. Baranov catch.", fleet = "Fishery"),
    assumption("F", "selectivity", "Constant logistic by sex. Fixed slope, estimated midpoint.", fleet = "Fishery"),
    assumption("catch", "weight", "Emphasis factor 300 on total catch.", fleet = "Fishery"),
    assumption("catch", "composition", "Multinomial length composition, nominal N 25.", fleet = "Fishery"),
    assumption("index", "selectivity", c("Estimated double logistic by sex.",
      "Estimated logistic by sex.",
      "Logistic by sex. Female midpoint apparently fixed at age 23, see p. 11."), survey = surveys),
    assumption("index", "timing", "No explicit survey time fraction in the index equation.", survey = surveys),
    assumption("index", "likelihood", "Lognormal biomass with annual survey uncertainty.", survey = surveys),
    assumption("index", "composition", "Multinomial length or age composition, nominal N 200.", survey = surveys),
    assumption("index", "age_years", c("2002, 2012", "2010, 2016, 2018, 2022"),
      "BSAI SAFE 2024 pp. 5-6", survey = surveys[2:3], notes = "Page 9 lists only 2010 for Aleutian ages."),
    assumption("index", "coverage", "Surveys measure non-overlapping stock components. All are relative indices."),
    assumption("q", "model", c("Estimated constant.", "Fixed at 0.18.", "Estimated constant."), survey = surveys))


  records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                  inputs = inputs, outputs = outputs)
  for (name in names(records)) {
    header <- names(read.csv(text = readLines(file.path("database", paste0(name, ".csv")), n = 1L)))
    stopifnot(identical(names(records[[name]]), header))
  }
  path <- "database/candidates.csv"
  register <- read.csv(path, colClasses = "character", na.strings = "", fileEncoding = "UTF-8")
  row <- which(register$candidate_id == candidate_id)
  stopifnot(length(row) == 1L, register$official_stock_id[row] == "10002",
            register$candidate_unit_id[row] == "noaa_stocksmart_10002")
  candidate <- register[row, ]
  candidate$matched_stock_id <- stock_id
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"
  candidate$weights_evidence <- "SAFE p. 7 provides sex-specific growth and weight equations. Weight at integer age reconstructed."
  candidate$maturity_evidence <- "SAFE Table 7-4 gives female maturity for ages 2-25."
  candidate$output_evidence <- "SAFE Tables 7-5 to 7-9 give model parameters, age-specific abundance, biomass, recruitment, F and projections."
  candidate$review_date <- "2026-12-31"
  candidate$decision_reason <- paste("Partial import from 2024 SAFE Model 16.0b. Ineligible for the catch-age screen.",
    "Fishery length composition cannot supply observed catch at age. Sparse survey age samples digitized.")
  candidate$notes <- paste("NOAA Stock SMART 10002 uses Reinhardtius evermanni and SAFE uses Atheresthes evermanni.",
    "2026 projection based on 2024 full assessment.")
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
    source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
    stopifnot(register$match_status[row] == "new", register$import_status[row] == "not_started",
              !stock_id %in% read.csv("database/stocks.csv")$stock_id,
              !assessment_id %in% read.csv("database/assessments.csv")$assessment_id)
    for (name in names(records)) {
      write.table(records[[name]], file.path("database", paste0(name, ".csv")),
                  sep = ",", append = TRUE, row.names = FALSE, col.names = FALSE,
                  qmethod = "double", na = "", eol = "\n")
    }
    replace_candidate_register_row(path, row, candidate, candidate_id)
  }
  message(assessment_id, " prepared ", nrow(inputs), " inputs, ", nrow(outputs),
          " outputs and ", nrow(assumptions), " assumptions.")
  invisible(c(records, list(candidates = candidate)))
}

added <- import_kamchatka()

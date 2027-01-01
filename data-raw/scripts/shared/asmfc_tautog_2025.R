# Extract vector values from the pinned English assessment PDF.
# Object numbers are specific to this edition. No fitted curves are used as inputs.
tautog_source <- function() {
  src <- "shared/asmfc_tautog_2025"
  manifest <- read.csv(file.path("data-raw/provenance", src, "sources.csv"))
  path <- file.path("source_cache", src, manifest$file[1])
  pdf <- readBin(path, "raw", file.size(path))
  stopifnot(digest::digest(pdf, serialize = FALSE, algo = "sha256") == manifest$sha256[1])
  pdf
}

tautog_plot <- function(pdf, page) {
  ids <- c(368, 944, 1416, 1903, 408, 413, 418, 423, 698, 838, 848, 853, 858, 863, 868,
           984, 989, 994, 999, 1179, 1319, 1329, 1334, 1339, 1344,
           1456, 1461, 1466, 1671, 1771, 1781, 1786, 1791, 1796,
           1943, 2078, 2218, 2228, 2233, 2238)
  pages <- c(108, 223, 317, 414, 116:119, 174, 202, 204:208, 231:234, 270, 298, 300:303,
             325:327, 368, 388, 390:393, 422, 449, 477, 479:481)
  id <- ids[match(page, pages)]
  prefix <- paste0("\r", id, " 0 obj\r<</Filter/FlateDecode/Length ")
  j <- grepRaw(prefix, pdf, fixed = TRUE)[1] + nchar(prefix)
  sep <- ">>stream\r\n"
  k <- grepRaw(sep, pdf[j:(j + 40L)], fixed = TRUE)[1]
  n <- as.integer(rawToChar(pdf[j + seq_len(k - 1L) - 1L]))
  j <- j + k - 1L + nchar(sep)
  rawToChar(memDecompress(pdf[j + seq_len(n) - 1L], type = "gzip"))
}

tautog_coords <- function(z, pattern, fields) {
  marks <- regmatches(z, gregexpr(pattern, z, perl = TRUE))[[1]]
  t(vapply(strsplit(marks, "\\s+"), function(x) as.numeric(x[fields]), numeric(length(fields))))
}

tautog_circles <- function(z) {
  pattern <- "q 1 0 0 1 [0-9.]+ [0-9.]+ cm\\s+0 0 m\\s+[-0-9. ]+ c\\s+[-0-9. ]+ c"
  m <- tautog_coords(z, pattern, c(6, 7, 23))
  data.frame(x = m[, 1] + m[, 3] / 2, y = m[, 2], diameter = m[, 3])
}

tautog_scale <- function(z, step, index = FALSE) {
  tick <- if (index) "-5.98" else "-7.2"
  pattern <- paste0("q 1 0 0 1 [0-9.]+ [0-9.]+ cm\\s+0 0 m\\s+", tick, " 0 l")
  ticks <- tautog_coords(z, pattern, c(6, 7))
  y <- ticks[, 2]
  if (index) y <- y[ticks[, 1] == 59.76 & y > 299]
  stopifnot(length(y) >= 3L, all(diff(y) > 0), diff(range(diff(y))) < 0.025)
  step / mean(diff(y))
}

tautog_composition <- function(z, years) {
  m <- tautog_circles(z)
  stopifnot(max(abs(tail(m$diameter, 3) - 32.4 * c(.05, .2, .4))) < 0.011)
  m <- head(m, -3L)
  age <- 1 + (m$x - 86.4) * 11 / 360
  year <- 2024 - (m$y - 86.4) * (length(years) + 1) / 360
  stopifnot(max(abs(year - round(year))) < 0.002, max(abs(age - round(age))) < 0.002)
  d <- data.frame(year = round(year), age = round(age), p = round(m$diameter / 32.4, 4))
  stopifnot(!anyDuplicated(d[1:2]), all(d$age %in% 1:12), all(d$year %in% years),
            all(abs(tapply(d$p, d$year, sum) - 1) < .004))
  d
}

tautog_index <- function(z, years, step) {
  m <- subset(tautog_circles(z), x < 228 & y > 299)
  year <- min(years) + (m$x - 65.995) * diff(range(years)) / (221.86 - 65.995)
  stopifnot(max(abs(year - round(year))) < .005, !anyDuplicated(round(year)))
  data.frame(year = round(year), index = round((m$y - 305.6) * tautog_scale(z, step, TRUE), 4))
}

tautog_weight <- function(z, years, step) {
  pattern <- "q 1 0 0 1 74.4 [0-9.]+ cm\\s+0 0 m(?:\\s+[-0-9.]+ [-0-9.]+ l){30,}"
  lines <- regmatches(z, gregexpr(pattern, z, perl = TRUE))[[1]]
  stopifnot(length(lines) == 24L)
  lines <- lines[seq(1, 24, by = 2)]  # solid series, not the paired dashed means
  y <- vapply(strsplit(lines, "\\s+"), function(fields) {
    stopifnot(length(fields) == 11 + 3 * (length(years) - 1))
    as.numeric(fields[7]) + c(0, as.numeric(fields[seq(13, length(fields), 3)]))
  }, numeric(length(years)))
  weight <- round((y - 87.2) * tautog_scale(z, step), 3)
  stopifnot(all(weight >= 0), all(weight < 8))
  data.frame(year = rep(years, 12), age = rep(1:12, each = length(years)), kg = c(weight))
}

tautog_numbers <- function(z, years, step) {
  rect <- tautog_coords(z, "[0-9.]+ [0-9.]+ [0-9.]+ [0-9.]+ re\\s+B", 1:4)
  stopifnot(all(table(rect[, 1]) == 12), nrow(rect) == length(years) * 12)
  data.frame(year = rep(years, each = 12), age = rep(1:12, length(years)),
             thousands = round(rect[, 4] * tautog_scale(z, step)))
}

# Regional order follows the four Appendix 1 sections of the assessment.
tautog_metadata <- function(unit) {
  i <- match(unit, c("mari", "lis", "nj_nyb", "dmv"))
  pick <- function(...) list(...)[[i]]
  list(
    years = pick(1982, 1984, 1989, 1990):2024,
    M = pick(.16, .15, .15, .16),
    run = pick("MARI_RUN14.dat", "LIS_VER22_RUN.dat", "AUG29_KD_RAW.dat", "DMV_RUN_19_2025_Basic.dat"),
    title = pick(101, 216, 310, 407),
    catch_plot = pick(108, 223, 317, 414),
    catch = pick(20, 40, 60, 83), results = pick(22, 42, 62, 87),
    table = pick(2, 9, 16, 23), life = pick(4, 11, 18, 26),
    numbers = pick(174, 270, 368, 449), weights = pick(207, 302, 392, 480),
    compositions = pick(202, 298, 388, 477),
    surveys = data.frame(
      name = pick(c("MA trawl", "RI fall trawl", "RI seine", "MRIP"),
                  c("CT trawl", "NY Peconic trawl", "MRIP", "NY seine"),
                  c("NY seine", "NJ trawl", "MRIP"), "MRIP"),
      window = pick(c("Spring", "Sep-Nov", "Jun-Oct", "Mar-Dec"),
                    c("Apr-Jun", "May-Oct", "Mar-Dec", "Jul-Nov"),
                    c("May-Oct", "Jan-Oct", "Mar-Dec"), "Mar-Dec"),
      scope = pick(c("2+", "2+", "YOY", "2+"), c("1+", "1", "1+", "YOY"),
                   c("YOY", "1+", "1+"), "1+"),
      page = pick(116:119, 231:234, 325:327, 422),
      step = pick(c(1, .5, 5, 1), c(.5, .5, 1, 2), c(.2, 20, .5), 1),
      age_page = pick(c(204, 205, NA, 206), c(300, NA, 301, NA),
                      c(NA, 390, 391), 479)
    )
  )
}

tautog_table <- function(page, columns) {
  lines <- strsplit(page, "\n")[[1]]
  rows <- grep("^\\s*(19|20)[0-9]{2}\\s+[0-9,]+[.0-9]*\\s+[0-9]", lines, value = TRUE)
  data <- read.table(text = gsub(",", "", rows), fill = TRUE, na.strings = "-",
                     col.names = columns)
  stopifnot(!anyDuplicated(data$year), all(diff(data$year) == 1), max(data$year) == 2024)
  data
}

import_tautog <- function(unit) {
  cfg <- tautog_metadata(unit)
  years <- cfg$years
  stock <- paste0("asmfc_tautog_", unit)
  id <- paste0(stock, "_2025")
  register <- "database/candidates.csv"
  candidate_id <- paste0("ASMFC:TAUTOG_", toupper(unit))
  register_data <- read.csv(register, colClasses = "character", na.strings = "", check.names = FALSE)
  row <- which(register_data$candidate_id == candidate_id)
  stopifnot(length(row) == 1L)
  candidate <- register_data[row, ]
  region <- candidate$official_stock_id
  stopifnot(candidate$candidate_unit_id == stock, candidate$scientific_name == "Tautoga onitis")
  pdf <- tautog_source()
  pages <- pdftools::pdf_text(pdf)
  stopifnot(grepl(cfg$run, pages[cfg$title], fixed = TRUE))
  plot_data <- function(p) tautog_plot(pdf, p)
  table_ref <- function(n) paste("ASMFC 2025", region, "Table", n)
  ref <- function(p, title) paste("ASMFC 2025", region, "Appendix 1, PDF p.", p, title)
  fleet <- "Combined removals"
  stocks <- data.frame(
    stock_id = stock, charbonneau_id = NA, authority = "ASMFC", authority_stock_id = region,
    scientific_name = "Tautoga onitis", common_name = "Tautog",
    area = candidate$assessment_area, region = "US Atlantic coast", ocean = "Northwest Atlantic",
    notes = "Regional assessment and status determination."
  )
  assessments <- data.frame(
    assessment_id = id, stock_id = stock, assessment_year = 2025, terminal_year = 2024,
    estimate_terminal_year = 2024, assessment_type = "Update", model_family = "ASAP",
    model_version = "ASAP3", is_current = TRUE, is_applied = TRUE, framework_year = 2016,
    assessment_url = candidate$detailed_source_url, framework_url = NA, data_url = NA,
    model_url = NA, repository_url = NA, assumptions_status = "partial",
    inputs_status = "partial", outputs_status = "partial",
    notes = paste("October 2025 regional update.", cfg$run,
                  "Base estimates and retrospectively adjusted status values are separate.")
  )
  setting <- function(component, name, value, reference, survey = NA, notes = NA) {
    data.frame(assessment_id = id, component, fleet = NA, survey, sex = NA, region,
               season = NA, setting = name, value, source_reference = reference, notes)
  }
  life <- table_ref(cfg$life)
  survey_ref <- table_ref(cfg$table + 1)
  surveys <- cfg$surveys
  assumptions <- rbind(
    setting("model", "base_run", cfg$run, ref(cfg$title, "run header")),
    setting("model", "years", paste(range(years), collapse = "-"), life),
    setting("population", "plus_group", "12+", life),
    setting("mortality", "fixed_M_per_year", cfg$M, life),
    setting("catch", "fleet", "Commercial harvest + recreational harvest + dead releases", life),
    setting("catch", "recreational_release_mortality", .025, life),
    setting("index", "sampling_window", surveys$window,
            ifelse(surveys$name == "MA trawl", "ASMFC 2025 MARI PDF p. 15", survey_ref), surveys$name,
            paste("Reported age scope", surveys$scope, "Exact within-year fractions unavailable.")),
    if (unit == "dmv") setting("index", "applied_CV", .6, "ASMFC 2025 DMV PDF p. 77", "MRIP",
                               "Constant CV used instead of the GLM estimates in Table 25."),
    if (unit == "lis") setting("index", "likelihood_weight", "Reduced", "ASMFC 2025 LIS PDF p. 36",
                               "NY seine", "Exact weight not recovered."),
    if (unit != "mari") setting("spawning", "fraction_year_before_SSB", .42, life)
  )

  input <- function(type, measure, basis, value, units, src, year = NA, age = NA,
                    survey = NA, fleet = NA, origin = "official_table", change = NA,
                    notes = NA, obs = NA, sample_size = NA) {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex = NA,
               region, season = NA, year, year_basis = ifelse(is.na(year), NA, "calendar_year"),
               age, value, unit = units, sampling_time = NA, source_type = origin,
               source_reference = src, transformation = change, notes, observation_id = obs,
               length_bin = NA, length_bin_lower = NA, length_bin_upper = NA, sample_size,
               age_error = NA, partition = NA, weight_bin = NA)
  }
  out <- function(type, measure, value, units, src, year, age = NA, origin = "official_table",
                  notes = NA, scenario = "base") {
    data.frame(assessment_id = id, type, measure, fleet = NA, survey = NA, sex = NA, region,
               season = NA, year, age, age_group = NA, value, se = NA, lwr = NA, upr = NA,
               unit = units, source_type = origin, source_reference = src, notes, scenario)
  }

  # Annual catches. The release column already contains the dead fraction.
  removals <- tautog_table(pages[cfg$catch], c("year", "harvest", "dead", "commercial"))
  catch_ref <- table_ref(cfg$table)
  # Where sector sums and the Fleet 1 observations differ, keep both
  # sources. Do not substitute the plotted predictions for observations.
  panel <- cfg$catch_plot
  plotted <- tautog_index(plot_data(panel), years, if (unit == "mari") 1000 else 500)
  sectors <- round(rowSums(removals[match(years, removals$year), 2:4]), 1)
  stopifnot(all(plotted$year == years))
  if (unit %in% c("mari", "nj_nyb")) {
    stopifnot(all(abs(sectors - plotted$index) < 1))
    total <- input("catch", "total_biomass", "biomass", sectors, "tonnes",
                   catch_ref, years, fleet = fleet, origin = "reconstructed_source_input",
                   change = "Recreational harvest + dead releases + commercial harvest.",
                   obs = paste0("removals_", years))
  } else {
    stopifnot(sum(abs(sectors - plotted$index) > 1, na.rm = TRUE) > 30)
    total <- input("catch", "total_biomass", "biomass", round(plotted$index, 1), "tonnes",
                   ref(panel, "Total Catch, Fleet 1"), years, fleet = fleet, origin = "digitized",
                   change = "Observed symbols on linear axis.",
                   notes = "Model observations differ from sums of tabulated sector removals.",
                   obs = paste0("removals_", years))
  }
  inputs <- rbind(
    input("catch", "landings_biomass", "biomass", removals$harvest, "tonnes", catch_ref,
          removals$year, fleet = "Recreational"),
    input("catch", "discard_biomass", "biomass", removals$dead, "tonnes", catch_ref,
          removals$year, fleet = "Recreational", notes = "Release mortality only."),
    input("catch", "landings_biomass", "biomass", removals$commercial, "tonnes", catch_ref,
          removals$year, fleet = "Commercial", notes = "Blank cells remain missing."),
    total,
    input("maturity", "maturity_at_age", "proportion", c(0, 0, .8, rep(1, 9)), "proportion",
          life, age = 1:12, notes = if (unit == "dmv") "Model table differs from prose on PDF p. 76." else NA),
    input("M", "natural_mortality_at_age", "per_year", cfg$M, "per year", life, age = 1:12)
  )

  # The two weight matrices are for catch and for both SSB and 1 January.
  for (p in cfg$weights + 0:1) {
    catch <- p == cfg$weights
    d <- tautog_weight(plot_data(p), years, if (p == 303) .5 else 1)
    inputs <- rbind(inputs, input(
      if (catch) "catch_weight" else "weight",
      if (catch) "catch_weight_at_age" else "weight_at_age",
      "kg_per_fish", d$kg, "kg", ref(p, if (catch) "WAA matrix 1" else "WAA matrix 2"),
      d$year, d$age, fleet = if (catch) fleet else NA, origin = "digitized",
      change = "Solid line coordinates by age to 0.001 kg.",
      notes = if (catch) "All removals. Zeros on plotted baseline retained." else "SSB and 1 January weights."
    ))
  }

  # ASAPplots uses symbol diameter proportional to the observed number fraction.
  composition <- function(page, survey = NA) {
    d <- tautog_composition(plot_data(page), years)
    catch <- is.na(survey)
    series <- if (catch) "removals" else survey
    input(if (catch) "catch" else "index", "proportion_at_age", "proportion_numbers",
          d$p, "proportion", ref(page, paste("Age Comps", series)), d$year, d$age,
          survey, if (catch) fleet else NA, "digitized",
          "Circle diameter divided by 32.4 per legend. No rescaling.",
          "Only plotted symbols retained. Resolution about 0.0003. Age 12 is 12+.",
          paste0(series, "_", d$year))
  }
  inputs <- rbind(inputs, composition(cfg$compositions))
  for (j in seq_len(nrow(surveys))) {
    s <- surveys[j, ]
    p <- s$page
    d <- tautog_index(plot_data(p), years, s$step)
    name <- s$name
    units <- if (name == "MRIP") {
      if (unit %in% c("mari", "lis")) "standardized CPUE" else "catch per angler-trip"
    } else if (s$scope == "YOY") "fish per haul" else "fish per tow"
    if (unit == "dmv") {
      x <- tautog_table(pages[85], c("year", "index", "se", "cv", "ess"))
      stopifnot(max(abs(d$index - x$index[match(d$year, x$year)])) < .001)
      obs <- paste0(name, "_", x$year)
      inputs <- rbind(inputs,
        input("index", "relative_abundance_index", "index_scale", x$index, units,
              table_ref(25), x$year, survey = name, obs = obs, sample_size = x$ess,
              notes = "Table ESS before any multinomial reweighting. March-December."),
        input("index", "index_sd", "index_scale", x$se, units,
              table_ref(25), x$year, survey = name, obs = obs, notes = "Reported CPUE standard error."),
        input("index", "abundance_index_cv", "relative_scale", x$cv, "ratio",
              table_ref(25), x$year, survey = name, obs = obs)
      )
    } else {
      inputs <- rbind(inputs, input(
        "index", if (s$scope == "YOY") "recruitment_index" else "relative_abundance_index",
        "index_scale", d$index, units, ref(p, paste("Index Value", name)), d$year,
        survey = name, origin = "digitized", obs = paste0(name, "_", d$year),
        change = "Observed symbol ordinate on linear scale. No scaling across surveys.",
        notes = paste(s$window, "Age scope", s$scope, "per", survey_ref)
      ))
    }
    if (!is.na(s$age_page)) inputs <- rbind(inputs, composition(s$age_page, name))
  }

  # Keep the unadjusted terminal year comparable to earlier years.
  annual <- tautog_table(pages[cfg$results], c("year", "ssb", "r", "f", "mean_f"))
  terminal <- grep("2024\\*", strsplit(pages[cfg$results], "\n")[[1]], value = TRUE)
  adjusted <- scan(text = gsub(",", "", sub(".*2024\\*", "", terminal)), quiet = TRUE)
  stopifnot(identical(annual$year, years), length(adjusted) == 2)
  result_ref <- table_ref(cfg$life + 1)
  n <- tautog_numbers(plot_data(cfg$numbers), years, if (unit == "dmv") 2000 else 5000)
  discrepancy <- abs(n$thousands[n$age == 1] / 1000 - annual$r) > .007
  # LIS Appendix 1 age-1 estimates depart from Table 12 from 2014 onward.
  # Keep those series distinct rather than splicing the table into the plot.
  stopifnot(identical(years[discrepancy], if (unit == "lis") 2014:2024 else integer()))
  outputs <- rbind(
    out("population", "numbers_at_age", n$thousands, "thousands",
        ref(cfg$numbers, "ASAP Estimated NAA"), n$year, n$age, "digitized",
        if (unit == "lis") "LIS_VER22 stacked bars, nearest thousand. Age 1 differs from Table 12. Age 12+."
        else "Stacked bar heights by age, nearest thousand fish. Age 12 is 12+.",
        if (unit == "lis") "appendix_ver22" else "base"),
    out("biomass", "SSB", annual$ssb, "tonnes", result_ref, years),
    out("recruitment", "recruitment", annual$r, "millions", result_ref, years, age = 1),
    out("mortality", "fishing_mortality_summary", annual$f, "per year", result_ref, years,
        notes = "Annual F. Table does not specify averaging ages."),
    out("mortality", "mean_fishing_mortality", annual$mean_f[-(1:2)], "per year", result_ref,
        years[-(1:2)], notes = "Three-year mean F ending in year shown."),
    out("biomass", "SSB", adjusted[1], "tonnes", result_ref, 2024,
        scenario = "retrospectively_adjusted"),
    out("mortality", "mean_fishing_mortality", adjusted[2], "per year", result_ref, 2024,
        notes = "Three-year mean F for 2022-2024.", scenario = "retrospectively_adjusted")
  )

  candidate$matched_stock_id <- stock
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"
  candidate$decision_reason <- paste(
    "Partial 2025 ASAP import. Sector removals, observed composition symbols, indices,",
    "weights, biology, annual results and numbers at age recovered.",
    "Exact age matrices, full likelihood weights and sampling fractions remain unresolved."
  )
  records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                  inputs = inputs, outputs = outputs)
  if ("--write" %in% commandArgs(TRUE)) {
    source("data-raw/scripts/shared/candidate_register_io.R")
    stopifnot(!stock %in% read.csv("database/stocks.csv")$stock_id,
              !id %in% read.csv("database/assessments.csv")$assessment_id)
    for (name in names(records)) {
      path <- file.path("database", paste0(name, ".csv"))
      stopifnot(identical(names(records[[name]]), names(read.csv(text = readLines(path, n = 1L)))))
    }
    for (name in names(records)) {
      write.table(records[[name]], file.path("database", paste0(name, ".csv")), sep = ",",
                  qmethod = "double", row.names = FALSE, col.names = FALSE, na = "", append = TRUE)
    }
    replace_candidate_register_row(register, row, candidate, candidate_id)
  }
  records
}

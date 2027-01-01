# Read the two independently assessed units from the shared DFO report.
rock_sole_case <- function(area) {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  source("data-raw/scripts/shared/dfo_rock_sole_figures.R", local = TRUE)
  i <- match(area, c("5AB", "5CD"))
  stopifnot(!is.na(i))
  ab <- i == 1
  stock <- paste0("dfo_rock_sole_", tolower(area))
  id <- paste0(stock, "_2013")
  register <- read.csv("database/candidates.csv")
  cnd <- subset(register, candidate_unit_id == stock)
  stopifnot(nrow(cnd) == 1L, cnd$organization == "DFO",
            cnd$scientific_name == "Lepidopsetta spp.",
            cnd$assessment_area == paste("DFO Major Statistical Area", area),
            cnd$inventory_assessment_year == 2013, cnd$screening_status == "screened",
            is.na(cnd$matched_stock_id) || !nzchar(cnd$matched_stock_id) ||
              cnd$matched_stock_id == stock,
            cnd$detailed_source_url == "https://waves-vagues.dfo-mpo.gc.ca/Library/363948.pdf")
  cnd$matched_stock_id <- stock
  cnd$match_status <- "matched"
  cnd$import_status <- "partial"
  region <- cnd$assessment_area
  report <- cnd$detailed_source_url
  pdf <- "source_cache/shared/dfo_rock_sole_bc/363948.pdf"
  bytes <- readBin(pdf, "raw", file.size(pdf))
  stopifnot(as.character(openssl::sha256(bytes)) ==
              "b2c62eb5a5b20ef8fb1f8e3dee4521793c4ee91dce99feecc6f8774bed0ab5a7")
  stream <- function(offset, size) memDecompress(bytes[offset + seq_len(size)], "gzip")
  pages <- suppressMessages(pdftools::pdf_text(pdf))
  stocks <- pacific_database_row("stocks", stock_id = stock, authority = "DFO",
    authority_stock_id = cnd$official_stock_id, scientific_name = cnd$scientific_name,
    common_name = cnd$stock_name, area = region, region = "British Columbia",
    ocean = "Northeast Pacific", notes = cnd$notes)
  assessments <- pacific_database_row("assessments", assessment_id = id, stock_id = stock,
    assessment_year = 2013L, terminal_year = 2013L, estimate_terminal_year = 2014L,
    assessment_type = "full_assessment", model_family = "Awatea",
    model_version = paste("Female-only statistical catch-at-age,", area, "base case"),
    is_current = TRUE, is_applied = TRUE, assessment_url = report, data_url = cnd$inventory_url,
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste("November 2013 peer review, SAR 2014/039, Research Document 2016/009.",
      "Female catches include estimated 2013 removals. Historical age compositions, recruitment,",
      "exploitation and SSB include figure readings. Missing exact weights, composition sample sizes,",
      "numerical N and exploitation by age and native files."))

  input <- function(type, measure, basis, value, unit, ref, year = NA_integer_, age = NA_integer_,
                    fleet = "", survey = "", sex = "", sampling_time = NA_real_,
                    source_type = "official_table", transformation = "", notes = "",
                    observation_id = "") {
    pacific_database_row("inputs", assessment_id = id, type = type, measure = measure,
      basis = basis, year = year, year_basis = ifelse(is.na(year), "", "calendar_year"),
      region = region, age = age, value = value, unit = unit, fleet = fleet, survey = survey,
      sex = sex, sampling_time = sampling_time, source_type = source_type,
      source_reference = paste(report, ref), transformation = transformation,
      notes = notes, observation_id = observation_id)
  }
  rows <- function(page, size, years, table = NULL) {
    lines <- trimws(unlist(strsplit(pages[page], "\n", fixed = TRUE)))
    if (!is.null(table)) lines <- lines[seq.int(grep(table, lines, fixed = TRUE)[1], length(lines))]
    fields <- strsplit(gsub(",", "", lines), "[[:space:]]+")
    fields <- fields[lengths(fields) == size & vapply(fields, function(z) z[1] %in% years, TRUE)]
    d <- matrix(suppressWarnings(as.numeric(unlist(fields))), ncol = size, byrow = TRUE)
    stopifnot(all(d[, 1] == years), nrow(d) == length(years))
    d
  }
  removals <- rows(65:66, 9, 1945:2013)
  catches <- input("catch", "catch_biomass", "biomass", removals[, if (ab) 4 else 8],
    "t", "Table A.8, 2013 female catch column and Eq. A.11", year = removals[, 1],
    fleet = "Trawl", sex = "female", sampling_time = .5,
    notes = ifelse(removals[, 1] == 2013,
      "Estimated from 2012 commercial catch and 2013 survey removals.",
      "Includes survey catch and observed or reconstructed discards. Rounded tonnes."))

  surveys <- if (ab) "QCS Synoptic" else c("HS Assemblage", "HS Synoptic")
  survey_years <- if (ab) list(c(2003, 2004, seq(2005, 2013, 2))) else
    list(c(1984, 1987, 1989, 1991, 1993, 1995, 1996, 1998, 2000, 2002, 2003),
         seq(2005, 2013, 2))
  biomass <- do.call(rbind, lapply(seq_along(surveys), function(g) {
    page <- if (ab) 154 else c(129, 145)[g]
    ref <- if (ab) "Table C.9" else c("Table C.3", "Table C.6")[g]
    z <- rows(page, 7, survey_years[[g]], paste0(ref, "."))
    rbind(
      input("index", "total_biomass", "biomass", z[, 2], "t", ref, year = z[, 1],
            survey = surveys[g], sampling_time = .5,
            notes = sprintf("Survey biomass. Bootstrap bounds %g to %g t. Analytic CV %g.",
                            z[, 4], z[, 5], z[, 7])),
      input("index", "biomass_index_cv", "relative_scale", z[, 6], "ratio", ref,
            year = z[, 1], survey = surveys[g],
            notes = "Bootstrap CV before reweighting. Choice of analytic vs bootstrap CV unconfirmed.")
    )
  }))

  cpue_names <- if (ab) "Trawl CPUE" else c("Early trawl CPUE", "Recent trawl CPUE")
  cpue <- do.call(rbind, lapply(seq_along(cpue_names), function(g) {
    ref <- if (ab) "Table B.7 and Fig. F.2" else c("Table B.13", "Table B.10")[g]
    if (!ab) ref <- paste(ref, "and Fig. F.23")
    d <- if (ab) rows(84:85, 7, 1966:2012) else if (g == 1)
      rows(88, 7, 1954:1995) else rows(86, 11, 1996:2012)
    k <- if (g == 1) 4 else 9
    note <- if (g == 1)
      sprintf("Long-term lognormal index. 95%% bounds %g to %g. Reported SE %g.",
              d[, 5], d[, 6], d[, 7]) else
      sprintf("Combined index. Bootstrap 95%% bounds %g to %g.", d[, 10], d[, 11])
    input("index", "relative_biomass_index", "index_scale", d[, k], "relative index", ref,
          year = d[, 1], survey = cpue_names[g], sampling_time = .5, notes = note)
  }))

  maturity <- input("maturity", "maturity_at_age", "proportion", rows(167, 5, 1:12)[, 5],
    "proportion mature", "Table D.3 model column and section D.1.3", age = 1:12, sex = "female",
    notes = "Pooled surveys, observed through age 5 and fitted thereafter. Age class 12 is 12+.")
  fixed_m <- if (ab) input("M", "natural_mortality_at_age", "per_year", .2, "per year",
    "p. 8, base case", age = 1:12, sex = "female", source_type = "official_document",
    notes = "One fixed rate for all years and age classes.")
  compositions <- rock_sole_ages(ab, stream, input)
  inputs <- rbind(catches, biomass, cpue, maturity, fixed_m, compositions)
  stopifnot(all(is.finite(inputs$value)))

  assumption <- function(component, setting, value, ref, survey = "", notes = "") {
    pacific_database_row("assumptions", assessment_id = id, component = component,
      region = region, setting = setting, value = as.character(value), sex = "female",
      survey = survey, source_reference = paste(report, ref), notes = notes)
  }
  series <- c(surveys, cpue_names)
  assumptions <- rbind(
    assumption("population", "structure",
      "One female population per area, annual classes 1 to 12+, 1945 to start of 2014. Class a represents age [a-1,a).",
      "Table E.1 and E.4.1-E.4.5"),
    assumption("population", "initial_state", "Unfished equilibrium in 1945, plus group retains survivors.",
               "E.4-E.6 and E.4.9"),
    assumption("recruitment", "model",
      "Beverton-Holt on previous start-year SSB, age class 1, lognormal with -variance/2. R0 uniform(100,100000), h beta(13.4,2.4).",
      "Table 1 and equations E.10, E.24"),
    assumption("recruitment", "log_sd", .6, "E.5.2"),
    assumption("M", "natural_mortality", if (ab) "Fixed 0.2 across years and ages." else
      "Single estimated rate across years and ages, normal prior mean 0.2, SD 0.04.", "p. 8 and Table 1"),
    assumption("catch", "removals",
      "One known midyear catch equals vulnerable biomass times exploitation. Age-specific survival is exp(-M) times one minus exploitation.",
      "E.2, E.3, E.11-E.13 and E.2 assumptions 1-2"),
    assumption("F", "selectivity", if (ab)
      "Half-Gaussian to plateau. Fishery normal priors on full-selection age (8.2,2.46) and log left variance (2,0.6)." else
      "Half-Gaussian to plateau. Fishery full-selection age uniform(2,10) and log left variance uniform(-10,5).",
      "Table 1, E.7 and E.4.10"),
    assumption("index", "observation_model",
      "Lognormal relative to selected biomass after half of natural mortality and half of removals.",
      "E.14 and E.20"),
    assumption("index", "process_cv", if (ab) c(.25,.20) else c(.35,.20,.20,.30),
      "Table E.4 and E.25", series, "Added in quadrature to observation CV."),
    assumption("q", "catchability", "Separate constant q. Log q uniform(-15,15).",
               "Table 1 and E.14", series),
    assumption("q", "selectivity", ifelse(series %in% cpue_names, "Shared fishery selectivity.",
      if (ab) "Half-Gaussian to plateau. Full-selection age normal(7.3,2.19), log left variance normal(2.2,0.66)." else
        "Half-Gaussian to plateau. Full-selection age uniform(1,10), log left variance uniform(-10,5)."),
      "Table 1 and E.4.10", series),
    assumption("catch", "age_composition",
      "Weighted female number proportions at midyear. Coleraine robust likelihood, Francis mean-age reweighting three times.",
      "D.10, E.2, E.15, E.19, E.26-E.30 and p. 180"),
    assumption("catch", "effective_sample_sizes", "unknown", "E.6.1",
               notes = "Numbers of sampled trips or tows do not establish final fitting weights."),
    assumption("biology", "growth_Linf_cm", c(53.081,46.439)[i], "Table D.2 and Figs. D.3-4"),
    assumption("biology", "growth_rate_per_year", c(.19417,.20976)[i], "Table D.2"),
    assumption("biology", "growth_t0_years", c(.19798,.14575)[i], "Table D.2"),
    assumption("biology", "log_length_weight_a", c(-12.175,-11.966)[i], "Table D.1 and D.1"),
    assumption("biology", "length_weight_exponent_b", c(3.2622,3.1948)[i], "Table D.1 and D.1"),
    assumption("biology", "weight_at_age",
      "Fixed from growth. Weight in kg = exp(log_length_weight_a) times length in cm raised to b.",
      "D.1, D.2 and E.4.6", notes = "Within-class timing and exact input vector unknown."),
    assumption("biology", "spawning_biomass", "Start-year mature female biomass, fixed maturity.",
               "E.6 and E.9")
  )
  output <- function(type, measure, value, unit, ref, year = NA_integer_, age = NA_integer_,
                     survey = "", lwr = NA_real_, upr = NA_real_,
                     source_type = "official_table", notes = "") {
    pacific_database_row("outputs", assessment_id = id, type = type, measure = measure,
      year = year, age = age, sex = "female", survey = survey, region = region,
      value = value, unit = unit, lwr = lwr, upr = upr, source_type = source_type,
      source_reference = paste(report, ref), notes = notes)
  }
  quantiles <- function(label, type, measure, unit, note, ..., par = FALSE) {
    page <- (if (ab) 213 else 245) - par
    tab <- (if (ab) 2 else 12) - par
    lines <- trimws(strsplit(pages[page], "\n", fixed = TRUE)[[1]])
    z <- strsplit(lines[startsWith(lines, paste0(label, " "))], "[[:space:]]+")
    z <- z[lengths(z) == 4L]
    stopifnot(length(z) == 1L)
    y <- as.numeric(gsub(",", "", z[[1]][2:4]))
    stopifnot(all(is.finite(y)), all(diff(y) >= 0))
    output(type, measure, y[2], unit, paste0("Table F.", tab, ", ", label),
           lwr = y[1], upr = y[3], ...,
           notes = paste("Posterior median, 5th and 95th percentiles.", note))
  }
  outputs <- rbind(
    quantiles("B0", "biomass", "SSB", "t", "Initial unfished equilibrium.", year = 1945),
    quantiles("B2014", "biomass", "SSB", "t", "Start of 2014.", year = 2014),
    quantiles("u2013", "mortality", "harvest_rate", "proportion",
              "Catch divided by midyear vulnerable biomass.", year = 2013),
    quantiles("MSY", "management", "msy", "t/year", "Maximum sustainable yield."),
    quantiles("BMSY", "management", "Bmsy", "t", "Female spawning biomass at MSY."),
    quantiles("uMSY", "management", "exploitation_rate_at_msy", "proportion", "Exploitation at MSY."),
    quantiles("BLim", "management", "LRP", "t", "Historical minimum SSB in 1966-2005."),
    quantiles("BTar", "management", "target_spawning_biomass", "t",
              if (ab) "Average SSB in 1977-85." else "Average SSB in 1971-80."),
    quantiles("0.4BMSY", "management", "biomass_reference_point_0.4_BMSY", "t", "Limit reference point."),
    quantiles("0.8BMSY", "management", "biomass_reference_point_0.8_BMSY", "t", "Upper stock reference."),
    if (!ab) quantiles("M1", "mortality", "natural_mortality_average_parameter", "per year",
                       "Time- and age-invariant M.", par = TRUE),
    do.call(rbind, lapply(seq_along(series), function(g)
      quantiles(paste0("q", g), "catchability", "q", if (series[g] %in% surveys) "ratio" else
                "relative index per t", "Series order in Table E.4.", survey = series[g], par = TRUE))),
    rock_sole_history(ab, stream, output)
  )
  list(stocks = stocks, assessments = assessments, assumptions = assumptions,
       inputs = inputs, outputs = outputs, candidates = cnd)
}

import_rock_sole <- function(area) {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
  case <- rock_sole_case(area)
  path <- "database/candidates.csv"
  register <- read.csv(path)
  key <- case$candidates$candidate_id
  j <- which(register$candidate_id == key)
  stopifnot(length(j) == 1L, register$candidate_unit_id[j] == case$stocks$stock_id,
            !case$stocks$stock_id %in% read.csv("database/stocks.csv")$stock_id)
  do.call(append_pacific_case, case[1:5])
  replace_candidate_register_row(path, j, case$candidates, key)
}

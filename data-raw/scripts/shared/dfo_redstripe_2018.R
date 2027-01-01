# Build either DFO unit from the same checked PDF. No network access is needed.
redstripe_case <- function(area) {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  source("data-raw/scripts/shared/pacific_figure.R", local = TRUE)
  source("data-raw/scripts/shared/dfo_redstripe_figures.R", local = TRUE)
  i <- match(area, c("north", "south"))
  stopifnot(!is.na(i))
  north <- i == 1
  stock <- paste0("dfo_redstripe_bc_", area)
  register <- read.csv("database/candidates.csv", stringsAsFactors = FALSE)
  cnd <- subset(register, candidate_unit_id == stock)
  stopifnot(nrow(cnd) == 1L, cnd$organization == "DFO",
    cnd$scientific_name == "Sebastes proriger",
    cnd$assessment_area == c("PMFC 5DE", "PMFC 3CD5ABC")[i],
    cnd$inventory_assessment_year == 2018,
    cnd$screening_status == "screened",
    is.na(cnd$matched_stock_id) || !nzchar(cnd$matched_stock_id) ||
      cnd$matched_stock_id == stock,
    cnd$detailed_source_url == "https://waves-vagues.dfo-mpo.gc.ca/Library/40987449.pdf")
  cnd$matched_stock_id <- stock
  cnd$match_status <- "matched"
  cnd$import_status <- "partial"
  id <- paste0(stock, "_2018")
  report <- cnd$detailed_source_url
  pdf <- "source_cache/shared/dfo_redstripe_bc_2018/40987449.pdf"
  sha <- "26417c6867152195c95a7609f343b5331e2dfad0f9c2bd8e3c962c139af946aa"
  raster <- function(...) pacific_pdf_raster(pdf, sha, ...)
  stopifnot(as.character(openssl::sha256(readBin(pdf, "raw", file.size(pdf)))) == sha)
  pages <- suppressMessages(pdftools::pdf_text(pdf))
  region <- cnd$assessment_area

  stocks <- pacific_database_row("stocks", stock_id = stock, authority = "DFO",
    authority_stock_id = cnd$official_stock_id, scientific_name = cnd$scientific_name,
    common_name = cnd$stock_name, area = region, region = "British Columbia",
    ocean = "Northeast Pacific",
    notes = paste("DFO assessment unit defined by PMFC areas, which differ from management areas.", cnd$notes))
  assessments <- pacific_database_row("assessments", assessment_id = id, stock_id = stock,
    assessment_year = 2018L, terminal_year = 2017L, estimate_terminal_year = 2018L,
    assessment_type = "full_assessment", model_family = "Awatea",
    model_version = "Coleraine variant, Run 16", is_current = TRUE, is_applied = TRUE,
    assessment_url = report, data_url = cnd$inventory_url, assumptions_status = "partial",
    inputs_status = "partial", outputs_status = "partial",
    notes = paste("DFO Research Document 2021/014, base case for", region,
      "with catch through 2017 and female spawning biomass at the start of 2018.",
      "Age proportions and historical trajectories include figure readings.",
      "Native run files, exact age weights, effective sample sizes, N and F at age unavailable."))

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
  # Filter on exact table width and dates after isolating the table. Separators
  # in thousands are removed only after splitting the aligned numeric rows.
  rows <- function(page, label, width, years) {
    txt <- paste(pages[page], collapse = "\n")
    start <- regexpr(label, txt, fixed = TRUE)[1]
    stopifnot(start > 0)
    lines <- trimws(strsplit(substring(txt, start), "\n", fixed = TRUE)[[1]])
    lines <- sub("^Canada Vancouver +", "", lines)
    fields <- strsplit(gsub(",", "", lines), "[[:space:]]+")
    good <- fields[lengths(fields) == width & grepl("^[0-9]+[[:space:]]", lines)]
    x <- suppressWarnings(matrix(as.numeric(unlist(good)), ncol = width, byrow = TRUE))
    x <- x[seq_along(years), , drop = FALSE]
    stopifnot(all(is.finite(x)), all(x[, 1] == years))
    x
  }
  catch <- rows(44:46, "Table A.4.", 9, 1940:2017)
  totals <- input("catch", "catch_biomass", "biomass", catch[, 6 + i], "t",
    "pp. 37-39, Table A.4, area total", year = catch[, 1], fleet = "Combined fishery",
    notes = "Landed plus released catch, all fisheries combined by stock, at printed precision.")

  # Table E.1 defines the g order. The Canadian column block of Table B.8
  # is the series used in the run. Table B.10 is a later correction only.
  names_g <- if (north) c("HS Synoptic", "WCHG Synoptic") else
    c("GIG Historical", "WCVI Synoptic", "QCS Synoptic", "WCVI Triennial")
  pages_g <- if (north) c(74, 99) else c(56, 94, 81, 71)
  tabs <- if (north) c(13, 22) else c(4, 19, 16, 8)
  years <- if (north) list(seq(2005, 2017, 2), c(2006:2008, 2010, 2012, 2016)) else
    list(c(1967, 1969, 1971, 1973, 1976:1977, 1984, 1994), seq(2004, 2016, 2),
         c(2003:2005, seq(2007, 2017, 2)), c(1980, 1983, 1989, 1992, 1995, 1998, 2001))
  surveys <- do.call(rbind, lapply(seq_along(tabs), function(g) {
    label <- paste0("Table B.", tabs[g], ".")
    ref <- paste("p.", pages_g[g] - 7L, label, if (tabs[g] == 8) "Canada Vancouver" else "Eq. B.4")
    d <- rows(pages_g[g], if (tabs[g] == 8) "Canada Vancouver" else label, 7, years[[g]])
    rbind(
      input("index", "total_biomass", "biomass", d[, 2], "t", ref,
        year = d[, 1], survey = names_g[g], sampling_time = 0.5,
        notes = sprintf("Bootstrap bounds %g to %g t. Analytic CV %g.", d[, 4], d[, 5], d[, 7])),
      input("index", "biomass_index_cv", "relative_scale", d[, 6], "ratio", ref,
        year = d[, 1], survey = names_g[g],
        notes = "Published bootstrap CV before reweighting. Choice of bootstrap vs analytic CV unconfirmed.")
    )
  }))
  cpue_ref <- paste0("Table C.", 11 + i, ".")
  cpue <- rows(130 + i, cpue_ref, 12, 1996:2017)
  commercial <- "Commercial bottom-trawl CPUE"
  cpue_inputs <- rbind(
    input("index", "relative_biomass_index", "index_scale", cpue[, 9], "relative index",
      cpue_ref, year = cpue[, 1], survey = commercial, sampling_time = 0.5,
      notes = sprintf("Combined delta-lognormal, geometric mean one. Bootstrap 95%% bounds %g to %g.",
                      cpue[, 10], cpue[, 11])),
    input("index", "biomass_index_cv", "relative_scale", cpue[, 12], "ratio",
      paste(cpue_ref, "and section C.6"), year = cpue[, 1], survey = commercial,
      notes = "Combined bootstrap SE was used as the initial CV, before process error.")
  )

  mat <- rows(155:156, "Table D.10.", 6, 1:25)
  maturity <- input("maturity", "maturity_at_age", "proportion", c(mat[, 6], rep(1, 15)),
    "proportion mature", "section 6.3, Table D.10 final column and Fig. D.22",
    age = 1:40, sex = "female",
    source_type = rep(c("official_table", "official_document"), c(25, 15)),
    notes = "Shared female ogive. The text specifies full maturity above age 10 and a 40+ group.")
  compositions <- redstripe_ages(north, raster, input)
  inputs <- rbind(totals, surveys, cpue_inputs, maturity, compositions)

  assumption <- function(component, setting, value, ref, sex = "", survey = "", notes = "") {
    pacific_database_row("assumptions", assessment_id = id, component = component,
      region = region, setting = setting, value = as.character(value), sex = sex,
      survey = survey, source_reference = paste(report, ref), notes = notes)
  }
  series <- c(names_g, commercial)
  sex <- c("female", "male")
  assumptions <- rbind(
    assumption("population", "structure",
      "Two sexes, annual time step, age classes 1-40+, one fishery. Class a represents age [a-1,a).",
      "Table E.1 and E.4.1-E.4.5"),
    assumption("population", "initial_state", "Unfished equilibrium in 1940, no prior fishing.",
               "E.4.9, E.4-E.6"),
    assumption("recruitment", "model",
      "Beverton-Holt with lognormal deviations, age class 1 split equally by sex. Steepness prior Beta(4.574,2.212).",
      "E.1, E.10, E.17 and E.6.3"),
    assumption("recruitment", "log_sd", 0.6, "Table E.1 and Run 16, Appendix F"),
    assumption("M", "natural_mortality",
      "Estimated separately by sex, constant over age and time. Normal prior mean 0.11, SD 0.011.",
      "E.4.8, Tables F.1 and F.15", sex = sex),
    assumption("F", "removals",
      "Midyear exploitation equals catch divided by vulnerable biomass. Survival includes one minus age-specific exploitation.",
      "E.2-E.3 and E.11-E.13"),
    assumption("index", "observation_model",
      "Lognormal relative to vulnerable biomass after half of annual M and half the catch.",
      "E.14, E.20 and E.4.13"),
    assumption("index", "process_cv",
      if (north) c(.5, .5, .34) else c(.5, .3, .25, .5, .2), "E.6.2, E.25 and Run 16",
      survey = series, notes = "Added in quadrature once to the original CV."),
    assumption("q", "catchability", "Separate scalar q with uniform prior on log q.",
               "E.6.3 and Tables F.2 and F.16", survey = series),
    assumption("q", "selectivity",
      ifelse(series == "WCVI Triennial", "Fixed half-Gaussian, no ages.",
        "Estimated half-Gaussian with male age shift and informative priors."),
      "E.4.10 and E.6.3", survey = series),
    assumption("catch", "age_composition",
      "Weighted joint age and sex proportions for fishery and surveys at midyear. Robust likelihood, Francis mean-age reweighting.",
      "D.11, Table E.1, E.15, E.19 and E.6.2"),
    assumption("biology", "growth_Linf_cm", if (north) c(40.6, 33.9) else c(37.9, 31.1),
      "Research survey, Table D.8", sex),
    assumption("biology", "growth_rate_per_year", if (north) c(.16304, .22552) else c(.16391, .19015),
      "Research survey, Table D.8", sex),
    assumption("biology", "growth_t0_years", if (north) c(-1.496, -1.575) else c(-1.459, -2.805),
      "Research survey, Table D.8 and D.2", sex),
    assumption("biology", "length_weight_a", if (north) c(1.3985e-5, 1.36344e-5) else c(8.1572e-6, 9.6834e-6),
      "D.2.1, text preceding Table D.6", sex, notes = "Weight (kg) = a * length (cm)^b."),
    assumption("biology", "length_weight_exponent_b", if (north) c(2.9848, 2.9888) else c(3.1501, 3.0925),
      "Research survey, Table D.6", sex),
    assumption("biology", "weight_at_age",
      "Fixed by age and sex. No tabulated vectors or verified within-class timing for weight calculations.",
      "E.4.6, D.2.1-D.2.2"),
    assumption("biology", "spawning_biomass",
      "Mature females at the start of the year. Shared maturity fixed by age.",
      "E.6, E.9 and E.4.11")
  )

  output <- function(type, measure, value, unit, ref, year = NA_integer_, age = NA_integer_,
                     sex = "", survey = "", lwr = NA_real_, upr = NA_real_,
                     source_type = "official_table", notes = "") {
    pacific_database_row("outputs", assessment_id = id, type = type, measure = measure,
      year = year, age = age, sex = sex, survey = survey, region = region,
      value = value, unit = unit, lwr = lwr, upr = upr, source_type = source_type,
      source_reference = paste(report, ref), notes = notes)
  }
  # The posterior tables carry more digits than Tables 1-4 in the summary.
  parameters <- if (north) 220L else 296L
  derived <- parameters + 1L
  quantiles <- function(page, label, type, measure, unit, note, ...) {
    lines <- trimws(strsplit(pages[page], "\n", fixed = TRUE)[[1]])
    row <- strsplit(lines[startsWith(lines, paste0(label, " "))], "[[:space:]]+")
    row <- row[lengths(row) == 4L]
    stopifnot(length(row) == 1L)
    y <- as.numeric(gsub(",", "", row[[1]][2:4]))
    stopifnot(all(is.finite(y)), all(diff(y) >= 0))
    tab <- if (north) page - 216L else page - 278L
    output(type, measure, y[2], unit, paste0("Table F.", tab, ", ", label),
           lwr = y[1], upr = y[3], ...,
           notes = paste("Run 16 posterior median, 5th and 95th percentiles.", note))
  }
  outputs <- rbind(
    quantiles(derived, "B0", "biomass", "SSB", "t", "Initial unfished equilibrium, E.6.",
              year = 1940, sex = "female"),
    quantiles(derived, "B2018", "biomass", "SSB", "t", "Beginning of 2018.",
              year = 2018, sex = "female"),
    quantiles(derived, paste0("u2017,g=", length(series)), "mortality", "harvest_rate",
              "proportion", "Catch divided by vulnerable biomass at midyear, not instantaneous F.", year = 2017),
    quantiles(derived, "MSY", "management", "msy", "t/year", "Maximum sustainable yield."),
    quantiles(derived, "BMSY", "management", "Bmsy", "t", "Female spawning biomass at MSY.", sex = "female"),
    do.call(rbind, lapply(1:2, function(s)
      quantiles(parameters, paste0("M", s), "mortality", "natural_mortality_average_parameter",
                "per year", "Estimated time- and age-invariant M for this sex.", sex = sex[s]))),
    do.call(rbind, lapply(seq_along(series), function(g)
      quantiles(parameters, paste0("q", g), "catchability", "q",
                if (series[g] == commercial) "relative index per t" else "ratio",
                "Index order follows Table E.1 and E.4.3.", survey = series[g]))),
    redstripe_trajectories(north, raster, output)
  )
  list(stocks = stocks, assessments = assessments, assumptions = assumptions,
       inputs = inputs, outputs = outputs, candidates = cnd)
}

import_redstripe <- function(area) {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
  case <- redstripe_case(area)
  path <- "database/candidates.csv"
  register <- read.csv(path)
  key <- case$candidates$candidate_id
  j <- which(register$candidate_id == key)
  stopifnot(length(j) == 1L, register$candidate_unit_id[j] == case$stocks$stock_id,
            !case$stocks$stock_id %in% read.csv("database/stocks.csv")$stock_id)
  do.call(append_pacific_case, case[1:5])
  replace_candidate_register_row(path, j, case$candidates, key)
}

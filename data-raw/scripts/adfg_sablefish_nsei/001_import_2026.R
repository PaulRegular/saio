# Run from the SAIO root. Without --write the function returns the five tables.
nsei_2026 <- function() {
  stock <- "adfg_sablefish_nsei"
  id <- paste0(stock, "_2026")
  src <- read.csv(file.path("data-raw/provenance", id, "sources.csv"))
  files <- file.path("source_cache", stock, id, src$file)
  hash <- function(path) {
    bytes <- readBin(path, "raw", file.size(path))
    digest::digest(bytes, algo = "sha256", serialize = FALSE)
  }
  stopifnot(all(file.exists(files)), all(file.size(files) == src$bytes),
            all(vapply(files, hash, "") == src$sha256))
  model <- "v23_3f_3s_2016_FINAL_2026_Model.RDS"
  fit <- readRDS(files[basename(files) == model])
  d <- fit$obj$env$data
  b <- as.list(fit$obj$env$reportenv)
  years <- 1975:2025
  ages <- 2:31
  sexes <- c("male", "female")
  fleet <- "NSEI"
  survey <- "ADF&G longline"
  report <- "ADF&G RIR 1J26-13"
  stopifnot(d$nyr == length(years), d$nage == length(ages), d$nsex == 2,
            identical(as.numeric(d$lenbin), seq(41, 99, 2)),
            all(d$dmr == .16), max(abs(b$F - b$Fmort * b$fsh_slx)) < 1e-8,
            all(d$prop_fem == 1), abs(fit$opt$objective - 2075.614) < .001)

  stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "ADFG",
    authority_stock_id = "NSEI", scientific_name = "Anoplopoma fimbria", common_name = "Sablefish",
    area = "Northern Southeast Inside Subdistrict (NSEI)", region = "Southeast Alaska, USA",
    ocean = "Northeast Pacific", notes = paste("State-managed inside waters, including Chatham Strait.",
      "Separate management unit. Check biological overlap with federal Alaska sablefish."))
  assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = 2026,
    terminal_year = 2025, estimate_terminal_year = 2026, assessment_type = "annual",
    model_family = "SCAA", model_version = "v23_3f_3s_2016_FINAL", is_current = TRUE,
    is_applied = TRUE, framework_year = 2020, assessment_url = src$url[1],
    framework_url = NA, data_url = src$url[3], model_url = src$url[3],
    repository_url = "https://github.com/commfish/seak_sablefish",
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste("Table 1 identifies the applied run. The output README flags triplicated",
      "2024 survey ages. The later correction is separate. See source review for",
      "likelihood discrepancy, omitted age-length keys and reporting gaps."))

  # The archived model stores encounters in F. Mortality also depends on retention.
  keep <- d$retention[1,,]
  lethal <- sweep(b$F, 2:3, keep + .16 * (1 - keep), "*")
  stopifnot(max(abs(b$Z - lethal - .1)) < 1e-8, max(abs(b$S - exp(-b$Z))) < 1e-8)

  setting <- function(component, setting, value, source, notes = NA, sex = NA) {
    data.frame(assessment_id = id, component, fleet = NA, survey = NA, sex, region = NA,
               season = NA, setting, value, source_reference = source, notes)
  }
  assumptions <- rbind(
    setting("population", "ages", "2-31+ by sex. Equal recruitment by sex.", paste(report, "Table 4 and Eq. 8")),
    setting("biology", "annual_M", "0.1 fixed, all ages and years", paste(report, "p. 16")),
    setting("biology", "spawning_time", d$spawn_month, paste(model, "spawn_month")),
    setting("biology", "SSB", "Mature females at spawning, survey weights", "scaa_mod_v23.cpp, spawn_biom"),
    setting("biology", "biomass", "Both sexes at survey time, survey weights", "scaa_mod_v23.cpp, biom"),
    setting("catch", "retention_by_age", apply(d$retention, 3, paste, collapse = " "),
            paste(model, "retention"), "Ages 2 to 31+ in order.", sexes),
    setting("catch", "release_mortality", "0.16 of released fish", paste(model, "dmr")),
    setting("catch", "catchability_periods", "1975-1994, 1995-2021, 2022-2025", paste(report, "Table 9")),
    setting("index", "longline_periods", "1997-1999, 2000-2016, 2017-2025", paste(report, "Table 9")),
    setting("index", "survey_age_sample_2024", "2382 in original, 794 after correction",
            "output/tmb/README and both RDS data lists", "Age proportions are unchanged."),
    setting("biology", paste0("observed_age_given_true_age_", ages),
            apply(d$ageing_error, 1, paste, collapse = " "), paste(model, "ageing_error"),
            "Observed ages 2-31+ in order. Original rounded rows sum to 0.997-1.002."),
    setting("observations", "likelihood", "Lognormal indices and catch. Multinomial age and length compositions.",
            paste(report, "Table 8 and scaa_mod_v23.cpp"), "Tuned effective sample sizes by series and sex."))
  input <- function(type, measure, basis, value, unit, slot, year = NA, age = NA,
                    fleet = NA, survey = NA, sex = NA, timing = NA, obs = NA,
                    length_bin = NA, n = NA, notes = NA) {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex, region = NA, season = NA,
      year, year_basis = ifelse(is.na(year), NA, "calendar_year"), age, value = as.vector(value),
      unit, sampling_time = timing, source_type = "native_model",
      source_reference = paste(model, "obj$env$data", slot), transformation = NA, notes,
      observation_id = obs, length_bin, length_bin_lower = NA, length_bin_upper = NA,
      sample_size = n, age_error = NA, partition = NA, weight_bin = NA)
  }
  inputs <- rbind(
    input("catch", "landings_biomass", "biomass", d$data_catch, "tonnes", "data_catch",
          years, fleet = fleet, timing = d$fsh_month, obs = paste0("catch_", years)),
    input("catch", "log_catch_sd", "log_scale", d$sigma_catch, "log units", "sigma_catch",
          years, fleet = fleet, obs = paste0("catch_", years)),
    input("maturity", "maturity_at_age", "proportion", d$prop_mature, "proportion",
          "prop_mature", age = ages, sex = "female"),
    input("M", "natural_mortality_at_age", "per_year", rep(.1, length(ages)), "per year",
          "fixed log_M, RIR 1J26-13 p. 16", age = ages))
  for (k in seq_along(sexes)) {
    inputs <- rbind(inputs,
      input("weight", "weight_at_age", "kg_per_fish", d$data_srv_waa[1,,k], "kg",
            "data_srv_waa", age = ages, sex = sexes[k]),
      input("catch_weight", "catch_weight_at_age", "kg_per_fish", d$data_fsh_waa[1,,k],
            "kg", "data_fsh_waa", age = ages, fleet = fleet, sex = sexes[k]))
  }
  for (series in c("fsh_cpue", "srv_cpue", "mr")) {
    label <- switch(series, fsh_cpue = "NSEI fishery CPUE", srv_cpue = survey, mr = "Mark-recapture")
    units <- switch(series, fsh_cpue = "lb per hook", srv_cpue = "fish per hook", mr = "million fish")
    time <- if (series == "srv_cpue") d$srv_month else d$fsh_month
    y <- years[1] + d[[paste0("yrs_", series)]]
    obs <- paste(series, y, sep = "_")
    slot <- paste0("data_", series)
    measure <- switch(series, fsh_cpue = "relative_biomass_index", srv_cpue = "relative_abundance_index",
                      mr = "total_numbers")
    inputs <- rbind(inputs,
      input("index", measure, if (series == "mr") "numbers" else "index_scale",
            d[[slot]], units, slot, y, survey = label, timing = time, obs = obs,
            notes = "Model timing. Mark-recapture estimates refer to exploitable abundance."),
      input("index", "log_index_sd", "log_scale", d[[paste0("sigma_", series)]],
            "log units", paste0("sigma_", series), y, survey = label, obs = obs))
  }
  for (stream in c("fsh_age", "srv_age", "fsh_len", "srv_len")) {
    fishery <- startsWith(stream, "fsh")
    length_data <- endsWith(stream, "len")
    y <- years[1] + d[[paste0("yrs_", stream)]]
    slot <- paste0("data_", stream)
    values <- d[[slot]]
    n <- d[[paste0("n_", stream)]]
    eff <- d[[paste0("effn_", stream)]]
    grid <- expand.grid(year = y, bin = if (length_data) d$lenbin else ages,
                        sex = if (length_data) sexes else NA, stringsAsFactors = FALSE)
    j <- match(grid$year, y) + ifelse(grid$sex %in% "female", length(y), 0L)
    note <- if (length_data) "Fork length in cm, bins 41 to 99+." else "Ages 2-31+ pooled across sexes."
    notes <- paste(note, "Effective sample size", as.vector(eff)[j])
    if (stream == "srv_age") {
      i <- grid$year == 2024
      notes[i] <- paste(notes[i], "Applied sample count triplicated. See output/tmb/README.")
    }
    inputs <- rbind(inputs, input(if (fishery) "catch" else "index",
      if (length_data) "proportion_at_length" else "proportion_at_age", "proportion_numbers",
      values, "proportion", slot, grid$year, if (length_data) NA else grid$bin,
      fleet = if (fishery) fleet else NA, survey = if (fishery) NA else survey,
      sex = grid$sex, timing = if (fishery) d$fsh_month else d$srv_month,
      obs = paste(stream, grid$year, if (length_data) grid$sex else "combined", sep = "_"),
      length_bin = if (length_data) grid$bin else NA, n = as.vector(n)[j], notes = notes))
  }

  output <- function(type, measure, slot, unit, value, year, age = NA, sex = NA, se = NA, notes = NA,
                     origin = "native_model") {
    data.frame(assessment_id = id, type, measure, fleet = NA, survey = NA, sex,
      region = NA, season = NA, year, age, age_group = NA, value = as.vector(value), se,
      lwr = NA, upr = NA, unit, source_type = origin,
      source_reference = paste(model, "reportenv", slot), notes,
      scenario = ifelse(year == 2026, "projection", "base"))
  }
  grid <- expand.grid(year = 1975:2026, age = ages, sex = sexes, stringsAsFactors = FALSE)
  f <- subset(grid, year <= 2025)
  outputs <- rbind(
    output("population", "numbers_at_age", "N", "fish", b$N, grid$year, grid$age, grid$sex),
    output("mortality", "encounter_rate_at_age", "F", "per year", b$F, f$year, f$age,
           f$sex, notes = "Native F before retention and release mortality."),
    output("mortality", "fishing_mortality_at_age", "F, Z, retention, dmr", "per year", lethal,
           f$year, f$age, f$sex, origin = "derived_source_output",
           notes = "Encounter rate times retained fraction plus 16% of released fraction. Equals Z minus M."),
    output("biomass", "biomass_at_age", "biom", "kg", b$biom, grid$year, grid$age,
           grid$sex, notes = "At survey time."),
    output("biomass", "total_biomass", "tot_biom", "kg", b$tot_biom, 1975:2026,
           notes = "Both sexes at survey time."),
    output("biomass", "SSB", "tot_spawn_biom", "kg", b$tot_spawn_biom, 1975:2026,
           sex = "female", notes = "Female spawning biomass at 2/12 of year."),
    output("recruitment", "recruitment", "pred_rec", "fish", b$pred_rec, years, 2,
           se = unname(fit$rep$sd), notes = "Natural-scale SE from sdreport, both sexes."),
    output("mortality", "fishing_mortality_summary", "Fmort", "per year", b$Fmort, years,
           notes = "Fully selected rate before retention and release mortality."))
  list(stocks = stocks, assessments = assessments, assumptions = assumptions, inputs = inputs, outputs = outputs)
}

if (sys.nframe() == 0L && "--write" %in% commandArgs(TRUE)) {
  tab <- nsei_2026()
  target <- file.path("database", paste0(names(tab), ".csv"))
  stopifnot(!tab$stocks$stock_id %in% read.csv(target[1])$stock_id,
            !tab$assessments$assessment_id %in% read.csv(target[2])$assessment_id)
  for (i in seq_along(tab)) stopifnot(identical(names(tab[[i]]), names(read.csv(target[i], nrows = 0))))
  for (i in seq_along(tab)) write.table(tab[[i]], target[i], sep = ",", qmethod = "double",
     row.names = FALSE, col.names = FALSE, na = "", append = TRUE)
}

# Extract the age states only after matching the public fit to the report.
ices_cod_fit <- function(stock, id, run) {
  file <- paste0(run, ".RData")
  path <- file.path("source_cache", stock, id, file)
  manifest <- read.csv(file.path("data-raw/provenance", id, "sources.csv"))
  con <- file(path, "rb")
  hash <- tryCatch(openssl::sha256(con), finally = close(con))
  i <- match(file, manifest$file)
  stopifnot(tolower(manifest$sha256[i]) == as.character(hash))
  e <- new.env(parent = emptyenv())
  stopifnot(identical(load(path, envir = e), "fit"), e$fit$opt$convergence == 0,
            e$fit$sdrep$pdHess, max(abs(e$fit$sdrep$gradient.fixed)) < 1e-5)
  e$fit
}

# The final state is shared across the oldest ages. Preserve it once per year.
cod_state <- function(id, url, years, ages, estimate, sd, measure, type, unit,
                      groups = NA_character_, note = "") {
  stopifnot(identical(dim(estimate), dim(sd)), nrow(estimate) == length(ages),
            ncol(estimate) == length(years), all(is.finite(estimate)), all(sd >= 0))
  log_est <- as.vector(estimate)
  log_sd <- as.vector(sd)
  pacific_database_row("outputs", assessment_id = id, type = type, measure = measure,
    year = rep(years, each = length(ages)), age = ages, age_group = groups,
    value = exp(log_est), se = exp(log_est) * log_sd,
    lwr = exp(log_est - qnorm(.975) * log_sd), upr = exp(log_est + qnorm(.975) * log_sd),
    unit = unit, source_type = "native_model", source_reference = url,
    notes = paste(note, "Natural-scale delta SE and 95% log-Wald limits from the SAM log state and its reported SE."))
}

cod_f_states <- function(fit, id, url) {
  key <- as.integer(fit$conf$keyLogFsta[1, ])
  ages <- fit$conf$minAge:fit$conf$maxAge
  k <- key[key >= 0]
  stopifnot(identical(unique(k), seq_len(nrow(fit$pl$logF)) - 1L),
            sum(duplicated(k)) > 0, all(duplicated(k) == (seq_along(k) > max(k) + 1L)))
  group <- ages[key == max(key)]
  label <- paste0(min(group), "-", max(group), if (fit$conf$maxAgePlusGroup[1]) "+" else "")
  age <- c(ages[key >= 0 & key < max(key)], NA_integer_)
  cod_state(id, url, fit$data$years, age, fit$pl$logF, fit$plsd$logF,
    "fishing_mortality_at_age", "mortality", "per year",
    c(rep(NA_character_, length(age) - 1L), label),
    paste("fit$pl$logF. One state for ages", paste0(label, "."),
          if (grepl("baltic", id)) "Unreliable for advice." else ""))
}

greenland_cod <- function(assessment, assumptions, outputs) {
  id <- assessment$assessment_id
  offshore <- grepl("offshore", id)
  run <- if (offshore) "NWWG26_WOSC_v1" else "NWWG26_N-WISC_v1"
  url <- paste0("https://stockassessment.org/datadisk/stockassessment/userdirs/user3/", run, "/run/model.RData")
  fit <- ices_cod_fit(assessment$stock_id, id, run)
  d <- fit$data
  ages <- 2:10
  yrs <- 2000:2025
  stopifnot(all(d$years == yrs), fit$conf$minAge == 2, fit$conf$maxAge == 10,
            fit$conf$maxAgePlusGroup[1] == 1, all(d$natMor == .2),
            all(d$propM == 0), all(d$propF == 0), all(fit$conf$fbarRange == c(5,8)),
            all(d$sampleTimes == if (offshore) c(0,.615,.55) else c(0,.55)))
  # Numerical tables are retained with their own printed precision and intervals.
  check <- function(name, tab, tol) {
    rows <- outputs[outputs$measure == name, ]
    stopifnot(all(rows$year == yrs),
              max(abs(as.matrix(rows[c("value","lwr","upr")]) - tab)) < tol)
  }
  check("recruitment", stockassessment::rectable(fit), .501)
  check("SSB", stockassessment::ssbtable(fit), .501)
  check("Fbar", stockassessment::fbartable(fit), .0055)
  # The weight states include ten extra years after the assessment period.
  sw <- fit$pl$logSW[seq_along(yrs), ]
  cw <- fit$pl$logCW[seq_along(yrs), , 1]
  stopifnot(max(abs(rowSums(t(exp(fit$pl$logN)) * exp(sw) * d$propMat) -
                      stockassessment::ssbtable(fit)[,1])) < 1e-6)
  fleets <- attr(d, "fleetNames")
  obs <- function(i) {
    keep <- d$aux[, "fleet"] == i
    z <- d$aux[keep, ]
    pacific_database_row("inputs", assessment_id = id, year = z[, "year"],
      age = z[, "age"], year_basis = "calendar_year",
      type = if (i == 1) "catch" else "index",
      measure = "numbers_at_age", basis = if (i == 1) "numbers" else "index_scale",
      fleet = if (i == 1) fleets[i] else NA_character_,
      survey = if (i > 1) fleets[i] else NA_character_,
      sampling_time = if (i > 1) d$sampleTimes[i] else NA_real_,
      value = exp(d$logobs[keep]), unit = if (i == 1) "thousand fish" else "native survey index",
      source_type = "native_model", source_reference = url,
      transformation = "Exponentiated fit$data$logobs at its original year, fleet and age.",
      notes = "SAM likelihood input. Source NA cells kept missing. Catch age 10 is 10+. Survey scale absorbed by catchability.")
  }
  biology <- function(z, type, measure, basis, unit, field) {
    rows <- pacific_database_row("inputs", assessment_id = id, type = type, measure = measure,
      year_basis = "calendar_year", year = rep(yrs, times = length(ages)),
      age = rep(ages, each = length(yrs)), basis = basis, unit = unit,
      value = as.vector(z), source_type = "native_model", source_reference = url,
      transformation = paste0("fit$data$", field, " in original units. Only nonmissing cells retained."),
      notes = "Age 10 is 10+. Measured weights are separate from the fitted weight surfaces.")
    rows[!is.na(rows$value), ]
  }
  inputs <- rbind(do.call(rbind, lapply(seq_along(fleets), obs)),
    biology(d$stockMeanWeight, "weight", "weight_at_age", "kg_per_fish", "kg per fish", "stockMeanWeight"),
    biology(d$catchMeanWeight, "catch_weight", "catch_weight_at_age", "kg_per_fish", "kg per fish", "catchMeanWeight"),
    biology(d$propMat, "maturity", "maturity_at_age", "proportion", "proportion", "propMat"),
    biology(d$natMor, "M", "natural_mortality_at_age", "per_year", "per year", "natMor"))
  state <- function(log_est, log_sd, measure, type, unit, field) {
    cod_state(id, url, yrs, ages, log_est, log_sd, measure, type, unit,
              note = paste("Fitted", field, "for 2000-2025. Age 10 is 10+."))
  }
  extra <- rbind(
    state(fit$pl$logN, fit$plsd$logN, "numbers_at_age", "population", "thousand fish", "January N"),
    cod_f_states(fit, id, url),
    state(t(sw), t(fit$plsd$logSW[seq_along(yrs), ]), "weight_at_age", "biology", "kg per fish", "stock weight"),
    state(t(cw), t(fit$plsd$logCW[seq_along(yrs), , 1]), "catch_weight_at_age", "biology", "kg per fish", "catch weight"))
  extra$region <- outputs$region[1]
  inputs$region <- outputs$region[1]
  replace <- function(setting, value, note) {
    i <- which(assumptions$setting == setting)
    stopifnot(length(i) == 1L)
    assumptions$value[i] <<- value
    assumptions$notes[i] <<- note
    assumptions$source_reference[i] <<- url
  }
  replace("model_age_range", "2-10+", "No fishing state at age 2 in N-WISC. Both stocks have one F state at ages 9 and 10+.")
  timing <- paste(paste(fleets[-1], d$sampleTimes[-1]), collapse = ", ")
  replace("sampling_time_fraction_year", timing, "Survey fractions of year from fit$data$sampleTimes.")
  if (!offshore) replace("recruitment_process", "Piecewise constant with periods 2000-2010 and 2011-2025",
                          "SAM code 3 with a 2010 break. The printed description ends in 2024.")
  recovered <- c("catch_at_age_construction", "catch_weight_at_age_source",
    "stock_weight_at_age_source", if (offshore) {
      c("gillnet_survey", "bottom_trawl_age_index", "maturity_at_age")
    } else "survey_description")
  assumptions$notes[assumptions$setting %in% recovered] <-
    "Report description supplemented by native inputs from the run linked in model_url."
  fields <- c("keyLogFsta", "keyLogFpar", "keyVarObs", "keyVarF", "keyVarLogN", "obsCorStruct",
              "corFlag", "stockRecruitmentModelCode", "stockWeightModel", "catchWeightModel")
  cfg <- vapply(fit$conf[fields], function(x) {
    if (is.matrix(x)) paste(apply(x, 1, paste, collapse = " "), collapse = " / ")
    else paste(x, collapse = " ")
  }, character(1))
  settings <- pacific_database_row("assumptions", assessment_id = id, component = "model",
    setting = c(fields, "pre_spawning_mortality"), value = c(unname(cfg), "F = 0, M = 0"),
    source_reference = url, notes = paste("SAM configuration. Ages 2-10+ in columns. Fleet order:",
      paste(fleets, collapse = ", "), "with rows separated by /. Negative keys are inactive."))
  list(inputs = inputs, outputs = rbind(outputs, extra), assumptions = rbind(assumptions, settings))
}

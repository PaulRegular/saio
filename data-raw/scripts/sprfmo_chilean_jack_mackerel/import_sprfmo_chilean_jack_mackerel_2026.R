# Run from the repository root. Append a screened, unimported candidate with --write.
stock_id <- "sprfmo_chilean_jack_mackerel"
assessment_id <- paste0(stock_id, "_2026")
candidate_id <- "SPRFMO:CJM"
manifest <- read.csv(file.path("data-raw/provenance", assessment_id, "sources.csv"))
paths <- setNames(file.path("source_cache", manifest$cache_folder, manifest$file), manifest$file)
hashes <- vapply(paths, function(p) digest::digest(readBin(p, "raw", file.size(p)), serialize = FALSE, algo = "sha256"), character(1))
stopifnot(all(file.size(paths) == manifest$bytes), all(hashes == tolower(manifest$sha256)))
checks <- read.csv(paths["input-checksums.csv"])
native <- grep("^data/assessment/.*(1[.]06[.]ctl|_R[.]rep|1[.]06[.]dat|SC14_runs[.]csv)$",
               checks$file, value = TRUE)
verified <- checks[checks$file %in% native & !grepl("[.]ls_", checks$file), ]
stopifnot(nrow(verified) == 7L, all(hashes[basename(verified$file)] == verified$sha256))
url <- function(name) manifest$url[match(name, manifest$file)]

# Each source file has labelled blocks. Preserve rows of unequal length.
blocks <- function(name, prefix = "#") {
  text <- trimws(readLines(paths[name], warn = FALSE))
  text <- text[nzchar(text)]
  key <- startsWith(text, prefix)
  out <- split(text[!key], factor(cumsum(key)[!key], levels = seq_len(sum(key))))
  names(out) <- trimws(substring(text[key], 2L))
  out
}
vec <- function(x) scan(text = x, quiet = TRUE)
mat <- function(x) do.call(rbind, lapply(x, vec))
flat <- function(x) as.vector(t(x))
same <- function(x, y, tol = 1e-5) {
  stopifnot(length(x) == length(y), all(abs(x - y) <= tol * pmax(1, abs(y))))
}
dat <- blocks("1.06.dat")
h1 <- blocks("h1_1.06.ctl")
h2 <- blocks("h2_1.06.ctl")
files <- c("h1_1.06_1_R.rep", "h2_1.06_1_R.rep", "h2_1.06_2_R.rep")
fits <- lapply(files, blocks, prefix = "$")
years <- 1970:2026
ages <- 1:12
fleets <- strsplit(dat$Fnames, "%")[[1]]
surveys <- strsplit(dat$Inames, "%")[[1]]
time <- (as.numeric(dat$Imonths) - 1) / 12
units <- c(rep("thousand tonnes", 2), rep("source CPUE", 4))
stopifnot(identical(fleets, fits[[1]]$Fshry_names), identical(surveys, fits[[1]]$Index_names),
          all(as.numeric(dat$years) == range(years)), all(as.numeric(dat$ages) == range(ages)),
          all(h1$dataFile == "1.06.dat"), identical(h1$dataFile, h2$dataFile),
          all(vec(h2$SelMatrix[1]) == c(1, 1, 2, 1, 1, 1, 1, 2, 2, 1)),
          identical(h1$Pwtatage, h2$Pwtatage[1]), identical(h1$Pmatatage, h2$Pmatatage[1]))

stocks <- data.frame(
  stock_id, charbonneau_id = "", authority = "SPRFMO", authority_stock_id = "CJM",
  scientific_name = "Trachurus murphyi", common_name = "Chilean jack mackerel",
  area = "Southeast Pacific, coastal and offshore fisheries",
  region = "Southeast Pacific", ocean = "Southeast Pacific",
  notes = "SC14 Annex 12. One stock under H1. H2 South and H2 Far North are alternative partitions of the same fishery data.")
assessments <- data.frame(
  assessment_id, stock_id, assessment_year = 2026L, terminal_year = 2026L,
  estimate_terminal_year = 2026L, assessment_type = "annual", model_family = "JJM",
  model_version = "SC14 1.06 H1, H2", is_current = TRUE, is_applied = TRUE,
  framework_year = 2026L, assessment_url = url("Annex12.pdf"), framework_url = url("annex_text.qmd"),
  data_url = url("1.06.dat"), model_url = url(files[1]),
  repository_url = "https://github.com/SPRFMO/SC14_JM/tree/72ff041e737b9ce08bafb29155cd44ff3ee20f99/technical-annex-v2/data/assessment",
  assumptions_status = "partial", inputs_status = "complete", outputs_status = "partial",
  notes = paste("SC14 advice for 2027. H1 has blank scenario. The H2 South and H2 Far North outputs are alternatives.",
                "Catch totals for 2025 are preliminary and 2026 projected. No projections after 2026.",
                "See data-raw/source_reviews/sprfmo_chilean_jack_mackerel.md."))

input <- function(type, measure, basis, value, unit, ref, year = NA_integer_, age = NA_integer_,
                  fleet = "", survey = "", sampling_time = NA_real_, notes = "",
                  observation_id = "", length_bin = NA_real_, sample_size = NA_real_) {
  data.frame(assessment_id, type, measure, basis, fleet, survey, sex = "", region = "", season = "",
    year, year_basis = ifelse(is.na(year), "", "calendar_year"), age, value, unit, sampling_time,
    source_type = "native_model", source_reference = ref, transformation = "none", notes,
    observation_id, length_bin, length_bin_lower = NA_real_, length_bin_upper = NA_real_,
    sample_size, age_error = NA_integer_, partition = NA_integer_, weight_bin = NA_real_)
}
biology <- rbind(
  input("weight", "weight_at_age", "kg_per_fish", vec(h1$Pwtatage), "kg/fish",
        "h1_1.06.ctl Pwtatage", age = ages, notes = "H1 and H2 South. Population and spawning weights. Age 12+."),
  input("maturity", "maturity_at_age", "proportion", vec(h1$Pmatatage), "proportion",
        "h1_1.06.ctl Pmatatage", age = ages, notes = "H1 and H2 South. Age 12+."),
  input("M", "natural_mortality_at_age", "per_year", rep(vec(h1$N_Mort[1]), 12), "yr-1",
        "h1_1.06.ctl N_Mort and h1_1.06_1_R.rep M", age = ages,
        notes = "H1 and H2 South. Fixed, constant across ages and years. H2 Far North differs."))
catch <- mat(dat$Fcaton)
catch_note <- ifelse(years == 2026, "Projected full-year input. See SC14 technical annex Tables.",
                     ifelse(years == 2025, "Preliminary full-year input.", "Annual fleet catch."))
catch_inputs <- lapply(seq_along(fleets), function(k) {
  value <- mat(dat$Fwtatage)[(k - 1) * length(years) + seq_along(years), ]
  same(vec(fits[[1]][[paste0("Obs_catch_", k)]]), catch[k, ])
  rbind(
    input("catch", "catch_biomass", "biomass", catch[k, ], "thousand tonnes", "1.06.dat Fcaton",
          years, fleet = fleets[k], notes = catch_note),
    input("catch", "catch_cv", "relative_scale", vec(dat$Fcatonerr[k]), "ratio", "1.06.dat Fcatonerr",
          years, fleet = fleets[k], notes = "Input CV for the lognormal catch likelihood."),
    input("catch_weight", "catch_weight_at_age", "kg_per_fish", flat(value), "kg/fish", "1.06.dat Fwtatage",
          rep(years, each = 12), ages, fleet = fleets[k], notes = "Fleet weights supplied to JJM. Age 12+."))
})
index_inputs <- lapply(seq_along(surveys), function(k) {
  y <- vec(dat$Iyears[k])
  obs <- mat(fits[[1]][[paste0("Obs_Survey_", k)]])
  same(obs[, 1], y)
  same(obs[, 2], vec(dat$Index[k]))
  same(obs[, 4], vec(dat$Indexerr[k]))
  value <- mat(dat$Iwtatage)[(k - 1) * length(years) + seq_along(years), ]
  rbind(
    input("index", "relative_biomass_index", "index_scale", vec(dat$Index[k]), units[k], "1.06.dat Index and Imonths",
          y, survey = surveys[k], sampling_time = time[k],
          notes = if (k <= 2) "Acoustic biomass fitted with catchability." else "Catch rate on its native fleet-specific scale."),
    input("index", "index_sd", "index_scale", vec(dat$Indexerr[k]), units[k], "1.06.dat Indexerr",
          y, survey = surveys[k], sampling_time = time[k], notes = "Input standard error. JJM divides by the observed value for its log-scale error."),
    input("weight", "weight_at_age", "kg_per_fish", flat(value), "kg/fish", "1.06.dat Iwtatage",
          rep(years, each = 12), ages, survey = surveys[k], notes = "Index weights on the full year grid, including years without observations. Age 12+."))
})

# Composition rows retain native frequencies. Their scales differ between years.
composition <- function(type, age, counts, dates, samples, values, reference) {
  survey <- type == "index"
  bins <- if (age) ages else vec(dat$lengthbin)
  n <- length(bins)
  k <- which(as.integer(counts) > 0)
  sizes <- as.integer(counts[k])
  stopifnot(sum(sizes) == length(values))
  do.call(rbind, lapply(seq_along(k), function(j) {
    id <- k[j]
    y <- vec(dates[j])
    z <- mat(values[sum(sizes[seq_len(j - 1)]) + seq_len(sizes[j])])
    name <- if (survey) surveys[id] else fleets[id]
    field <- paste0(if (survey) "pobs_ind_" else if (age) "pobs_fsh_" else "pobs_len_fsh_", id)
    fitted <- mat(fits[[1]][[field]])
    same(y, fitted[, 1])
    same(z / rowSums(z), fitted[, -1], 1e-6)
    stopifnot(ncol(z) == n, length(vec(samples[j])) == length(y))
    input(type, if (age) "frequency_at_age" else "frequency_at_length",
          "native_frequency", flat(z), "source frequency", reference,
          rep(y, each = n), age = if (age) ages else NA_integer_,
          fleet = if (survey) "" else name, survey = if (survey) name else "",
          sampling_time = if (survey) time[id] else NA_real_,
          notes = paste(if (age) "Age 12+." else "Fork length in cm, 50+.",
                        "JJM normalizes each row. Sample size is the supplied multinomial weight."),
          observation_id = rep(paste(name, y, sep = "_"), each = n),
          length_bin = if (age) NA_real_ else bins, sample_size = rep(vec(samples[j]), each = n))
  }))
}
inputs <- rbind(biology, do.call(rbind, catch_inputs), do.call(rbind, index_inputs),
  composition("catch", TRUE, dat$FnumyearsA, dat$Fageyears, dat$Fagesample, dat$Fagecomp, "1.06.dat Fagecomp and Fagesample"),
  composition("catch", FALSE, dat$FnumyearsL, dat$Flengthyears, dat$Flengthsample, dat$Flengthcomp, "1.06.dat Flengthcomp and Flengthsample"),
  composition("index", TRUE, dat$Inumageyears, dat$Iyearsage, dat$Iagesample, dat$Ipropage, "1.06.dat Ipropage and Iagesample"))

# The two H2 components partition the same input data. Do not duplicate observations.
extract_run <- function(i) {
  fit <- fits[[i]]
  scenario <- c("", "H2 South", "H2 Far North")[i]
  f <- match(fit$Fshry_names, fleets)
  s <- match(fit$Index_names, surveys)
  stopifnot(identical(f, list(1:4, c(1L, 2L, 4L), 3L)[[i]]),
            identical(s, list(1:6, c(1L, 2L, 3L, 6L), 4:5)[[i]]))
  for (key in grep("^(Obs_catch_|pobs_|wt_fsh_|wt_ind_)", names(fit), value = TRUE)) {
    stopifnot(identical(fit[[key]], fits[[1]][[key]]))
  }
  output <- function(type, measure, year, value, unit, field, notes, age = NA_integer_, fleet = "",
                     survey = "", group = "", se = NA_real_, lo = NA_real_, hi = NA_real_,
                     source = "native_model") {
    data.frame(assessment_id, type, measure, fleet, survey, sex = "", region = "", season = "",
      year, age, age_group = group, value, se, lwr = lo, upr = hi, unit, source_type = source,
      source_reference = paste(files[i], field), notes, scenario)
  }
  annual <- function(type, measure, field, unit, description, age = NA_integer_) {
    raw <- mat(fit[[field]])
    z <- raw[raw[, 1] %in% years, ]
    same(z[, 1], years)
    d <- 2 * sqrt(log1p((z[, 3] / z[, 2])^2))
    same(z[, 4], z[, 2] * exp(-d), 3e-5)
    same(z[, 5], z[, 2] * exp(d), 3e-5)
    output(type, measure, years, z[, 2], unit, field,
           paste(description, "Hessian SE on the natural scale. Native bounds use two log-scale SDs."),
           age = age, se = z[, 3], lo = z[, 4], hi = z[, 5])
  }
  by_age <- function(type, measure, x, unit, field, note, fleet = "") {
    stopifnot(nrow(x) == length(years), ncol(x) == length(ages))
    output(type, measure, rep(years, each = 12), flat(x), unit, field, note, ages, fleet)
  }

  N <- mat(fit$N)[, -1]
  F <- mat(fit$TotF)
  M <- mat(fit$M)
  status <- mat(fit$msy_mt)
  ssb <- annual("biomass", "SSB", "SSB", "thousand tonnes", "Spawning biomass at 9.5/12.")
  bio <- annual("biomass", "total_biomass", "TotBiom", "thousand tonnes", "Start of year.")
  rec <- annual("recruitment", "recruitment", "R", "million fish", "Age 1.", 1L)
  same(N[, 1], rec$value)
  same(M, if (i == 3L) matrix(0.33, 57, 12) else matrix(0.28, 57, 12))
  same(rowMeans(F), status[, 6], 2e-5)
  same(F, Reduce("+", lapply(f, function(k) mat(fit[[paste0("F_age_", k)]])[, -1])))
  same(bio$value, N %*% vec(fit$wt_a_pop), 2e-5)
  spawn <- (as.numeric(dat$Pspwn) - 1) / 12
  same(ssb$value, (N * exp(-spawn * (M + F))) %*% (vec(fit$wt_a_pop) * vec(fit$mature_a)), 2e-5)
  fishery <- lapply(f, function(k) {
    field <- paste0("F_age_", k)
    number <- paste0("C_fsh_", k)
    predicted <- paste0("Pred_catch_", k)
    rbind(
      by_age("mortality", "fishing_mortality_at_age", mat(fit[[field]])[, -1], "yr-1", field,
             "Fleet F at age. Age 12+.", fleets[k]),
      by_age("catch", "predicted_catch_numbers_at_age", mat(fit[[number]])[, -1], "million fish",
             number, "Fitted removals. Age 12+.", fleets[k]),
      output("catch", "predicted_catch", years, vec(fit[[predicted]]),
             "thousand tonnes", predicted, "Fitted annual fleet catch.", fleet = fleets[k]))
  })
  indices <- lapply(s, function(k) {
    field <- paste0("Obs_Survey_", k)
    q_field <- paste0("q_", k)
    obs <- mat(fit[[field]])
    same(obs[, c(1, 2, 4)], mat(fits[[1]][[field]])[, c(1, 2, 4)])
    row <- match(obs[, 1], years)
    q <- mat(fit[[q_field]])
    qrow <- match(obs[, 1], q[, 1])
    wt <- mat(dat$Iwtatage)[(k - 1) * 57 + row, ]
    sel <- mat(fit[[paste0("sel_ind_", k)]])[row, -(1:2)]
    expected <- rowSums(N[row, ] * wt * sel * exp(-time[k] * (M[row, ] + F[row, ])))
    same(obs[, 3], q[qrow, 2] * expected, 2e-5)
    rbind(
      output("index", "predicted_index", obs[, 1], obs[, 3], units[k], field,
             "Fitted index at observed years.", survey = surveys[k]),
      output("catchability", "q", q[, 1], q[, 2], "index units per thousand tonnes",
             q_field, "Multiplier for vulnerable biomass, separate from selectivity.", survey = surveys[k]))
  })
  rbind(ssb, bio, rec,
    by_age("population", "numbers_at_age", N, "million fish", "N", "Beginning of year. Age 12+."),
    output("population", "total_numbers", years, rowSums(N), "million fish", "N",
           "Sum of beginning-of-year numbers over ages 1-12+. Covariances unavailable.",
           source = "derived_source_output"),
    by_age("mortality", "fishing_mortality_at_age", F, "yr-1", "TotF", "All fleets. Age 12+."),
    output("mortality", "mean_fishing_mortality", years, status[, 6], "yr-1", "msy_mt column 6",
           "Arithmetic mean of total F across all 12 ages.", group = "1-12+"),
    do.call(rbind, fishery), do.call(rbind, indices))
}
outputs <- do.call(rbind, lapply(seq_along(fits), extract_run))

# Keep alternative biology separate from the shared H1 and H2 South inputs.
assume <- function(component, setting, value, ref, fleet = "", survey = "", region = "", notes = "") {
  data.frame(assessment_id, component, fleet, survey, sex = "", region, season = "",
             setting, value, source_reference = ref, notes)
}
settings <- function(prefix, n) {
  vapply(seq_len(n), function(j) {
    keys <- paste0(prefix, j, c("_info", "_selchangeYear", "_selchange"))
    paste("info", h1[[keys[1]]], "change years", paste(h1[[keys[2]]], collapse = " "),
          "penalties", paste(h1[[keys[3]]], collapse = " "))
  }, character(1))
}
assumptions <- rbind(
  assume("population", "structure", "Annual 1970-2026 ages 1-12+, joint sexes. H1 one Southeast Pacific stock.",
         "SC14 Annex 12 Figure 1 and h1_1.06.ctl"),
  assume("population", "plus_group", "12", "annex_text.qmd and jjm.tpl Get_Bzero"),
  assume("population", "alternative_stock", "Chilean purse seines and offshore trawl. Chilean acoustic series, Chilean and offshore CPUE.",
         "h2_1.06.ctl SelMatrix row 1", region = "H2 South"),
  assume("population", "alternative_stock", "FarNorth fleet and both Peruvian CPUE series.",
         "h2_1.06.ctl SelMatrix row 1", region = "H2 Far North"),
  assume("N", "initialization", "Unfished equilibrium with plus group in 1959. Recruitment deviations and M-only survival before 1970.",
         "jjm.tpl Get_Bzero and h1_1.06_1_R.rep Rec_estimated_in_styr_endyr"),
  assume("N", "cohort_transition", "Survival exp(-M-total F) with accumulation at age 12. No separate abundance process.",
         "jjm.tpl population equations and annex_tables.qmd"),
  assume("R", "model", "Age 1 recruitment with log deviations. Beverton-Holt relationship, fixed steepness 0.65 and fixed sigma R 0.6.",
         "h1_1.06.ctl SrType, Steepness, SigmaR and h2_1.06.ctl"),
  assume("R", "stock_recruit_years", c("2000-2023", "2000-2023", "1970-2016"),
         "h1_1.06.ctl and h2_1.06.ctl Nyrs_sr", region = c("H1", "H2 South", "H2 Far North")),
  assume("M", "model", "Fixed instantaneous annual M, no age or year effects. H1 and H2 South 0.28, H2 Far North 0.33.",
         "h1_1.06.ctl and h2_1.06.ctl N_Mort, phase_Mage, Phase_Random_walk_M"),
  assume("biology", "spawning", "SSB = sum(N * stock weight * maturity * exp(-Z * 9.5/12)).",
         "1.06.dat Pspwn and jjm.tpl spmo_frac"),
  assume("biology", "alternative_weights_kg", h2$Pwtatage[2], "h2_1.06.ctl Pwtatage",
         region = "H2 Far North", notes = "Ages 1-12+. H2 South shares the H1 stock weights."),
  assume("biology", "alternative_maturity", h2$Pmatatage[2], "h2_1.06.ctl Pmatatage",
         region = "H2 Far North", notes = "Ages 1-12+. H2 South shares the H1 maturity."),
  assume("biology", "growth", "Fixed fork length Linf 73.56 cm, K 0.16, initial length 13.56 cm, sigma 0.09.",
         "h1_1.06.ctl Linf, K, Lo_len, Sigma_len", notes = "FarNorth size composition at 10-50+ cm."),
  assume("biology", "age_error", "Inactive. The Pageerr matrix in the data file is not applied.",
         "h1_1.06.ctl and h2_1.06.ctl AgeError"),
  assume("F", "model", "Annual fleet mortality times age-specific selectivity. Total F is summed across fleets.",
         "annex_tables.qmd and jjm.tpl Ftot", fleet = fleets),
  assume("F", "selectivity", settings("F", 4), "h1_1.06.ctl F1-F4 info, selchangeYear, selchange", fleet = fleets,
         notes = "Estimated age coefficients. The final coefficient extends across older ages."),
  assume("F", "alternative_selectivity", "The H2 Far North fit removes the 2021 change, retaining 1980, 1999, 2010 and 2020.",
         "h2_1.06.ctl F3_info and F3_selchangeYear", fleet = "FarNorth", region = "H2 Far North"),
  assume("catch", "likelihood", "Baranov catch, lognormal biomass likelihood, CV 0.05.",
         "1.06.dat Fcatonerr and annex_tables.qmd", fleet = fleets),
  assume("catch", "composition", c("Age", "Age", "Length", "Age"),
         "1.06.dat Fagecomp and Flengthcomp", fleet = fleets,
         notes = "Multinomial on row proportions with supplied effective input sample size. No age allocation for FarNorth."),
  assume("index", "likelihood", "Lognormal vulnerable biomass index with log SD equal to supplied SE divided by observed value.",
         "jjm.tpl obs_lse_ind and annex_tables.qmd", survey = surveys),
  assume("index", "sampling_time", as.character(time), "1.06.dat Imonths and jjm.tpl", survey = surveys,
         notes = "Fraction = (month - 1) / 12."),
  assume("index", "composition", "Multinomial on row proportions, with supplied effective sample sizes.",
         "1.06.dat Ipropage and Iagesample", survey = surveys[1:2]),
  assume("index", "selectivity", c(settings("I", 2), paste("Shared with", fleets[c(2, 3, 3, 4)])),
         "h1_1.06.ctl SelMatrix and I1-I6 settings", survey = surveys),
  assume("q", "model", c("Estimated with change in 2002.", rep("Constant estimated q.", 4), "Estimated with change in 2021."),
         "h1_1.06.ctl qMatrix, RW_q_yrs, qpowMatrix and fitted q blocks", survey = surveys,
         notes = "Power fixed at 1. CPUE and acoustic indices retain their own source scales."),
  assume("uncertainty", "method", "Hessian SEs on original scale for R, SSB and total biomass. Multiplicative bounds use 2 log SDs.",
         "jjm.tpl R_report", notes = "No posterior simulations, sensitivity projections or reconstructed age-specific bounds.")
)

candidate_path <- "database/candidates.csv"
register <- read.csv(candidate_path, colClasses = "character", na.strings = "", fileEncoding = "UTF-8")
row <- which(register$candidate_id == candidate_id)
stopifnot(length(row) == 1L, register$scientific_name[row] == stocks$scientific_name,
          register$candidate_unit_id[row] == stock_id)
candidates <- register[row, ]
candidates$matched_stock_id <- stock_id
candidates$match_status <- "matched"
candidates$import_status <- "partial"
candidates$survey_age_evidence <- paste("1.06.dat has two acoustic biomass indices and four catch-rate series.",
                                       "Central-southern and northern Chilean acoustic surveys have 9 and 16 years of age frequencies.")
candidates$decision_reason <- paste("SC14 Model 1.06. All four fleets and six indices retained, with H1 and both H2 components as alternative outputs.",
                                    "FarNorth has length compositions only. No age observations imputed.")
records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions, inputs = inputs, outputs = outputs)
for (name in names(records)) {
  header <- names(read.csv(text = readLines(file.path("database", paste0(name, ".csv")), n = 1L)))
  stopifnot(identical(names(records[[name]]), header))
}
if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
  source("data-raw/scripts/shared/candidate_register_io.R")
  stopifnot(register$match_status[row] == "new", register$import_status[row] == "not_started",
            !stock_id %in% read.csv("database/stocks.csv")$stock_id,
            !assessment_id %in% read.csv("database/assessments.csv")$assessment_id)
  for (name in names(records)) {
    write.table(records[[name]], file.path("database", paste0(name, ".csv")), sep = ",",
                append = TRUE, row.names = FALSE, col.names = FALSE, qmethod = "double", na = "")
  }
  replace_candidate_register_row(candidate_path, row, candidates, candidate_id)
}
message(assessment_id, " prepared ", nrow(inputs), " inputs, ", nrow(outputs),
        " outputs and ", nrow(assumptions), " assumptions.")

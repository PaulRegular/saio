# Run from the repository root. With no arguments, rebuild in memory.
# Use --write once, after screening, to add an absent assessment to local working tables.
id <- "natmirc_hake_namibia"
aid <- paste0(id, "_2025")
cache <- file.path("source_cache", id, aid)
manifest <- read.csv(file.path("data-raw/provenance", aid, "sources.csv"))
manifest$file <- file.path("source_cache", manifest$cache_folder, manifest$file)
checksum <- function(path) digest::digest(readBin(path, "raw", file.size(path)), "sha256", serialize = FALSE)
stopifnot(all(file.exists(manifest$file)),
          all(file.size(manifest$file) == manifest$bytes),
          all(vapply(manifest$file, checksum, "") == tolower(manifest$sha256)))

# The 2026 report confirms the baseline identity, but its rerun changed B/BMSY.
revision <- "9e5fdfc86165d6fb1e526ae567b269dc93c5d753"
repo <- "https://github.com/jimianelli/NamibianHake"
link <- function(path) paste0(repo, "/blob/", revision, "/", path)
stocks <- data.frame(
  stock_id = id, charbonneau_id = NA_character_, authority = "NatMIRC",
  authority_stock_id = "Namibian hake", scientific_name = "Merluccius capensis; Merluccius paradoxus",
  common_name = "Namibian hake", area = "Namibian waters", region = "Namibia",
  ocean = "Southeast Atlantic",
  notes = "Two hake species assessed together. Authority reference is the stock name. RAM v4.61 HAKESPPSAF is a discovery cross-reference."
)
assessments <- data.frame(
  assessment_id = aid, stock_id = id, assessment_year = 2025, terminal_year = 2025,
  estimate_terminal_year = 2025, assessment_type = "update", model_family = "ASPM",
  model_version = "Kathena and Ianelli (2025), m25 base case, ADMB",
  is_current = TRUE, is_applied = FALSE, framework_year = NA_integer_,
  assessment_url = link("vignettes/01-Namibian_hake_model_2025.qmd"),
  framework_url = NA_character_, data_url = link("mods/data/namhakdata25.dat"),
  model_url = link("mods/m25/nh.dat"), repository_url = paste0(repo, "/tree/", revision),
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = paste("The 2026 report identifies m25 as the accepted 2025 baseline.",
    "Application to final advice is unverified, so is_applied is conservatively FALSE.",
    "No m26 or sensitivity values included. Original composition frequencies and relative CPUE scales retained.",
    "Management procedure, model diagnostics, N and F at age and covariance remain incomplete.")
)

# Native 2025 control and observations, before the model pools ages.
control <- scan(file.path(cache, "mods/m25/nh.dat"), what = "", comment.char = "#", quiet = TRUE)
stopifnot(control[2] == "minus1,h7,asymp,sigmafixed,tvs", control[3] == "../data/namhakdata25.dat",
          control[123] == "54321")
years <- as.integer(control[5]):as.integer(control[6])
ages <- 0:as.integer(control[7])
lines <- readLines(file.path(cache, "mods/data/namhakdata25.dat"), warn = FALSE)
nums <- function(i) scan(text = paste(lines[i], collapse = " "), quiet = TRUE)
block <- function(i) do.call(rbind, lapply(i, nums))
start <- block(4:65)
mid <- block(68:129)
catch <- nums(c(132, 134, 136))
fish <- block(139:200)
cpue <- block(204:265)
survey <- block(267:328)
survey1 <- block(330:391)
survey2 <- block(393:454)
seal <- nums(c(459,460,462))
seal_cv <- nums(c(467,468,470))
mat <- nums(472)
stopifnot(nums(474) == 12345, length(catch) == length(years),
          all(start[, 1] == years), all(mid[, 1] == years), all(cpue[, 1] == years),
          all(survey[, 1] == years), all(fish[, 2] == years),
          all(survey1[, 2] == years), all(survey2[, 2] == years))

input <- function(type, measure, basis, value, unit, ref, year = NA, age = NA,
                  fleet = NA, survey = NA, time = NA, sample_size = NA, observation_id = NA,
                  notes = NA, transformation = NA, source_type = "native_model") {
  data.frame(assessment_id = aid, type, measure, basis, fleet, survey,
    sex = NA, region = NA, season = NA, year, year_basis = ifelse(is.na(year), NA, "calendar_year"),
    age, value, unit, sampling_time = time, source_type, source_reference = ref,
    transformation, notes, observation_id, length_bin = NA, length_bin_lower = NA,
    length_bin_upper = NA, sample_size, age_error = NA, partition = NA, weight_bin = NA)
}
trawl <- c("Survey 1", "Survey 2")
fishery <- "Combined commercial"
weight <- function(x, start_year) {
  input(if (start_year) "weight" else "catch_weight",
        if (start_year) "start_weight_at_age" else "catch_weight_at_age",
        "g_per_fish", as.vector(t(x[, -1])), "g_per_fish",
        if (start_year) "namhakdata25.dat:4-65, Wstrt" else "namhakdata25.dat:68-129, Wmid",
        year = rep(years, each = length(ages)), age = ages, fleet = if (!start_year) fishery else NA,
        notes = if (start_year) "Beginning of year. Used for spawning biomass and Survey 1." else
          "Midyear mass used to condition on catch and predict Survey 2.")
}
M <- as.numeric(control[8]) * 0.35606928 / ages[-1]^0.321921041
biology <- rbind(
  weight(start, TRUE), weight(mid, FALSE),
  input("maturity", "maturity_at_age", "proportion", mat, "proportion", "namhakdata25.dat:472", age = ages),
  input("M", "natural_mortality_at_age", "per_year", c(2 * M[1], M), "per_year",
        "m25/nh.dat and 2025 nh.tpl INITIALIZATION_SECTION, Specify_M", age = ages,
        source_type = "reconstructed_source_input",
        transformation = "M(a) = 2 * 0.35606928 / a^0.321921041 for a >= 1. M(0) = 2 * M(1).")
)
landings <- input("catch", "catch_biomass", "biomass", catch, "thousand_t",
                  "namhakdata25.dat:130-136", years, fleet = fishery, time = 0.5,
                  notes = "Midyear pulse. Last value is the 2025 model input, with final landings status unconfirmed.")

# Keep the unpooled values as supplied, including rounded zeros. All-zero years are placeholders.
composition <- function(x, ref, survey = NA, time = 0.5) {
  x <- x[rowSums(x[, 3:11]) > 0, ]
  yr <- rep(x[, 2], each = length(ages))
  commercial <- is.na(survey)
  early <- commercial & yr <= 1988
  input(if (commercial) "catch" else "index",
        ifelse(early, "frequency_at_age", "proportion_at_age"),
        ifelse(early, "native_frequency", "proportion_numbers"),
        as.vector(t(x[, 3:11])), ifelse(early, "native_frequency", "proportion"),
        ref, yr, ages, fleet = if (commercial) fishery else NA, survey = survey,
        time = time, sample_size = rep(x[, 1], each = length(ages)),
        observation_id = paste(if (commercial) "fishery" else survey, yr, sep = "_"),
        notes = "Age 8 is 8+. Sample size 50 is supplied but inactive in the profiled composition likelihood.")
}
indices <- function(x, cv, label, time, ref, seal = FALSE) {
  keep <- x > 0
  stopifnot(identical(keep, cv > 0))
  note <- if (seal) "Seal scat. Retained in file but excluded from objective by weight 0." else
    "Survey biomass in thousand tonnes. Model estimates catchability."
  rbind(
    input("index", if (seal) "recruitment_index" else "total_biomass",
          if (seal) "index_scale" else "biomass", x[keep], if (seal) "index" else "thousand_t",
          ref, years[keep], survey = label, time = time, notes = note),
    input("index", if (seal) "recruitment_index_cv" else "biomass_index_cv",
          "relative_scale", cv[keep], "ratio", ref, years[keep], survey = label, time = time, notes = note)
  )
}
cpue_names <- c("ICSEAF 1.3 + 1.4", "ICSEAF 1.5", "GLM", "Spanish winter",
                "Spanish summer", "Seven vessel (Olrac)")
cpue_inputs <- lapply(seq_along(cpue_names), function(i) {
  value <- cpue[, 1 + i]
  keep <- value > 0
  input("index", "relative_biomass_index", "index_scale", value[keep], "index",
        paste("namhakdata25.dat:201-265, CPUE", i), years[keep],
        survey = cpue_names[i], time = if (i == 5) 0 else 0.5,
        notes = if (i == 6) "Zero likelihood weight." else "Native relative scale. Timing is model timing.")
})
inputs <- rbind(
  biology, landings, composition(fish, "namhakdata25.dat:137-200"),
  do.call(rbind, cpue_inputs),
  indices(survey[, 2], survey[, 3], trawl[1], 0, "namhakdata25.dat:266-328, Survey 1"),
  indices(survey[, 4], survey[, 5], trawl[2], 0.5, "namhakdata25.dat:266-328, Survey 2"),
  composition(survey1, "namhakdata25.dat:329-391", trawl[1], 0),
  composition(survey2, "namhakdata25.dat:392-454", trawl[2], 0.5),
  indices(seal, seal_cv, "Seal scat", 0, "namhakdata25.dat:455-470", seal = TRUE)
)

# Original m25 outputs. No re-fit or conversion of the reported confidence limits.
result <- read.csv(file.path(cache, "original/mods/m25/nh_out.csv"), strip.white = TRUE)
bridge <- read.csv(file.path(cache, "mods/m25/nh_out.csv"), strip.white = TRUE)
same <- !result$Variable %in% c("B_Bmsy", "Cur_Bmsy")
stopifnot(identical(result[same, ], bridge[same, ]),
          identical(result$value[result$Variable == "Catch"], catch))
output <- function(key, type, measure, unit, notes, age = NA, bounds = TRUE) {
  x <- result[result$Variable == key, ]
  data.frame(assessment_id = aid, type, measure, fleet = NA, survey = NA, sex = NA,
    region = NA, season = NA, year = x$Year, age, age_group = NA, value = x$value, se = NA,
    lwr = if (bounds) x$ymin else NA, upr = if (bounds) x$ymax else NA, unit,
    source_type = "native_model", source_reference = paste("2025 m25/nh_out.csv,", key),
    notes, scenario = NA)
}
interval <- "Bounds use the estimate times exp(+/-2 log-scale SD), per nh.tpl."
outputs <- rbind(
  output("SSB", "biomass", "SSB", "thousand_t", paste("Combined spawners, ages 1-8+.", interval)),
  output("R", "recruitment", "recruitment", "billion_fish",
         paste("N at age 0. Thousand tonnes divided by grams per fish.", interval), age = 0),
  output("Depletion", "biomass", "SSB_ratio_to_unfished", "ratio",
         "SSB / 1964 SSB. Ratios of marginal bounds can invert and are not ratio intervals.", bounds = FALSE),
  output("B_Bmsy", "biomass", "SSB_ratio_to_SSBMSY", "ratio", "Original 2025 SSB / SSBMSY."),
  output("RY", "management", "replacement_yield", "thousand_t", "Annual replacement yield."),
  output("Catch_RY", "management", "catch_ratio_to_replacement_yield", "ratio", "Catch / replacement yield."),
  output("Cur_B0", "parameter", "terminal_SSB_ratio_to_unfished", "ratio", "2025. Bounds are estimate +/- 1.96 SE."),
  output("Cur_Bmsy", "parameter", "terminal_SSB_ratio_to_SSBMSY", "ratio", "2025. Bounds are estimate +/- 1.96 SE."),
  output("Cur_90", "parameter", "terminal_total_biomass_ratio_to_1990", "ratio", "2025. Bounds are estimate +/- 1.96 SE."),
  output("aveRY_90", "parameter", "mean_replacement_yield_since_1990", "thousand_t",
         "1990-2025. Bounds are estimate +/- 1.96 SE."),
  output("aveRY_last5", "parameter", "mean_replacement_yield_last_five_years", "thousand_t",
         "2020-2024. Bounds are estimate +/- 1.96 SE.")
)

# Configuration and parameter activation in this run.
assumption <- function(component, setting, value, ref, survey = NA, fleet = NA, notes = NA) {
  data.frame(assessment_id = aid, component, fleet, survey, sex = NA, region = NA,
             season = NA, setting, value, source_reference = paste("m25/nh.dat and 2025 nh.tpl,", ref), notes)
}
assumptions <- rbind(
  assumption("population", "stock_structure", "Both Namibian hake species pooled, sexes combined, ages 0-8+, 1964-2025.",
             "DATA_SECTION and Kathena & Ianelli 2025"),
  assumption("N", "initial_state", "Unfished equilibrium with estimated log spawning biomass, survival to age 8 and geometric plus group.",
             "Calculate_Initial_Age_Structure"),
  assumption("N", "survival", "Half natural mortality before and half after the midyear fishery, deterministic cohort survival.",
             "Project_forward"),
  assumption("M", "fixed_schedule", "Age dependent, constant across years. Both M estimation phases negative.",
             "INITIALIZATION_SECTION and Specify_M"),
  assumption("recruitment", "stock_recruit", "Beverton-Holt, steepness fixed at 0.7, capacity multiplier fixed at 1.",
             "Calculate_Initial_Age_Structure"),
  assumption("recruitment", "deviations", "Log recruitment deviations estimated for 1965-2025 with Gaussian penalty SD 0.7. Deviation y enters N(y+1,0).",
             "Set_Recruitment_Residuals, Calc_RecRes_Likelihood, Project_forward"),
  assumption("biology", "SSB", "Starting biomass fixed to the estimated virgin level. Later SSB sums N times maturity and start mass for ages 1-8+.",
             "Calculate_Initial_Age_Structure, Project_forward", notes = "Wstrt(y) enters SSB(y+1). The schedule is constant."),
  assumption("catch", "removals", "Aggregate catch biomass conditions the midyear harvest fraction through vulnerable biomass.",
             "Project_forward", fleet = fishery),
  assumption("F", "selectivity", "Estimated asymptotic logistic curves by period, scaled to max 1. Interpolated across the gap in periods.",
             "Specify_Select", fleet = fishery, notes = "1964-73, 1974-83, 1984-88, 1998-2001, 2002-05, 2006-09, 2010-13, 2014-17 and 2018-25."),
  assumption("catch", "age_composition", "Pool ages 0-2 and 7-8+, normalize and compare proportions at ages 2-7.",
             "PRELIMINARY_CALCS_SECTION and Calc_CAA_Likelihood", fleet = fishery),
  assumption("population", "composition_likelihood", "Profiled log residual dispersion with squared residuals weighted by observed proportion. Multinomial flag -1 leaves sample sizes inactive.",
             "Calc_CAA_Likelihood and Calc_CAAS_Likelihood"),
  assumption("index", "age_composition", "Pool observed ages 0-1 and 7-8+, normalize and compare at ages 1-7.",
             "PRELIMINARY_CALCS_SECTION and Calc_CAAS_Likelihood", survey = trawl,
             notes = "Prediction loop uses Age < APlus starting from 8. It does not pool predicted age 8 into 7."),
  assumption("index", "selectivity", "Shared fixed logistic curve with A50 0.95 and 50-95% width 0.15, normalized to max 1.",
             "INITIALIZATION_SECTION and Specify_Select", survey = trawl),
  assumption("index", "observation_model",
             c("Start-year vulnerable biomass at ages 1-8+.", "Midyear vulnerable biomass with half the fishery pulse."),
             "Project_forward and Calc_Survey_Like", survey = trawl,
             notes = "Log residual variance is supplied CV squared plus fixed 0.00001."),
  assumption("q", "survey_catchability", "Profiled through 2000 and after 2000. Log q(pre) - log q(post) centered at -0.1 with q_CV setting 0.032.",
             "Calc_Survey_Like", survey = trawl,
             notes = "Survey 2 has no post-2000 observations."),
  assumption("index", "CPUE",
             c("Midyear commercial biomass", "Midyear commercial biomass", "Midyear commercial biomass",
               "Midyear survey biomass", "Start-year survey biomass", "Midyear commercial biomass"),
             "Calc_CPUE_Like", survey = cpue_names,
             notes = paste("Profiled q. Log SD", control[56:61], "and likelihood weight", control[68:73])),
  assumption("index", "seal_scat", "Inactive, objective weight 0. Source label says age 1 but code uses N(y,0).",
             "Calc_Oneyearold_Likelihood and PROCEDURE_SECTION", survey = "Seal scat")
)

tables <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
               inputs = inputs, outputs = outputs)
stopifnot(nrow(inputs) == 2234, nrow(outputs) == 377,
          sum(inputs$measure == "proportion_at_age") == 630,
          sum(inputs$measure == "frequency_at_age") == 189,
          all(abs(outputs$value[outputs$measure == "SSB"] / 2846.22 -
                  outputs$value[outputs$measure == "SSB_ratio_to_unfished"]) < 1e-5))
message("Prepared ", aid, " with ", nrow(inputs), " inputs and ", nrow(outputs), " outputs.")

if ("--write" %in% commandArgs(TRUE)) {
  source("data-raw/scripts/shared/candidate_register_io.R")
  register <- "database/candidates.csv"
  candidates <- read.csv(register, na.strings = c("", "NA"))
  row <- which(candidates$candidate_id == "NatMIRC:Namibian_hake")
  stopifnot(length(row) == 1L, candidates$import_status[row] == "not_started",
            candidates$match_status[row] == "new",
            !id %in% read.csv("database/stocks.csv")$stock_id,
            !aid %in% read.csv("database/assessments.csv")$assessment_id)
  candidate <- candidates[row, ]
  candidate$matched_stock_id <- id
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"
  candidate$notes <- paste(candidate$notes, "Imported the original 2025 m25 baseline. Application to final advice unverified.")
  paths <- file.path("database", paste0(names(tables), ".csv"))
  for (i in seq_along(tables)) {
    stopifnot(identical(names(read.csv(text = readLines(paths[i], n = 1L))), names(tables[[i]])))
  }
  for (i in seq_along(tables)) {
    write.table(tables[[i]], paths[i], sep = ",", append = TRUE, col.names = FALSE,
                row.names = FALSE, na = "", qmethod = "double")
  }
  replace_candidate_register_row(register, row, candidate, candidate$candidate_id)
}

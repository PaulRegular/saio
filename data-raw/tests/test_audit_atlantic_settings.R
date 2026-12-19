# Run from the SAIO root. Settings transcribed independently from report
# PDF pages (counting the cover as page 1) and the identified native files.
assumptions <- read.csv("database/assumptions.csv", fileEncoding = "UTF-8")
expect <- function(id, component, setting, expected) {
  a <- assumptions
  z <- a[a$assessment_id == id & a$component == component & a$setting == setting, ]
  if (nrow(z) != 1L || is.na(z$value) || is.na(z$source_reference) ||
      !nzchar(trimws(z$source_reference)) ||
      gsub("\u2013", "-", z$value, fixed = TRUE) != expected) {
    stop(id, " / ", component, " / ", setting, " differs from the source review")
  }
}

# DFO 2026/010, PDF p. 35 and Tables 33, 36.
id <- "dfo_cod_3pn4rs_2025"
expect(id, "population", "plus_group", "11+")
expect(id, "recruitment", "mean_recruitment_periods", "1973-1990; 1991-2024")
expect(id, "M", "fixed_ages", "M at ages 2 and 3 is fixed at 1.0 and 0.65; ages 4+ are estimated from 1984.")

# DFO 2026/051, PDF pp. 6 and 14-15.
id <- "dfo_cod_3ps_2024"
expect(id, "F", "process_break", "A discontinuity is included at the 1993 moratorium")
expect(id, "catch", "landings_likelihood", "Censored likelihood using annual lower and upper landings bounds")
expect(id, "catch", "age_composition_likelihood", "Continuation-ratio logits for catch-at-age")
expect(id, "index", "zero_observations", "Censored survey likelihood retains zero catches as information on low abundance")

# DFO 2022/068, PDF pp. 22-23, 29. Fall M follows the spring model by region.
id <- "dfo_herring_4tvn_fall_2024"
expect(id, "M", "age_groups", "Ages 2-6 and 7-11+")
expect(id, "M", "process", "Log-M random walks with increment SD fixed at 0.075; initial-M prior mean 0.2")
expect(id, "biology", "maturity", "Knife-edge maturity between ages 3 and 4")

# CCAM model_repository/data/2025/{nm,pf,pm,tep}.dat and
# Rscripts/2025/surplus/read_data.R (survey time and fbarRange).
id <- "dfo_northern_mackerel_2025"
expect(id, "mortality", "natural_mortality", "Fixed 0.28 per year at ages 1-10+")
for (s in c("fraction_f_before_spawning", "fraction_m_before_spawning")) {
  expect(id, "biology", s, "0.47 for all modeled years and ages")
}
expect(id, "index", "tep_sampling_time", "0.47")
expect(id, "mortality", "Fbar_age_range", "5-10+")

# DFO 2019/026, PDF pp. 25-28. The inference figures identify Model 2.
id <- "dfo_sgsl_winter_flounder_2017"
expect(id, "index", "survey_timing", "0.71")
expect(id, "index", "catchability_prior", "log(q_RV) ~ Normal(-1.7, 0.7)")
expect(id, "model", "variant_interpretation", "Models 1-7 compared; main inference figures use Model 2")

# NAFO SCS 26/12, pp. 33, 35 (Table i.2).
id <- "dfo_greenland_halibut_2_3klmno_2026_mp"
controls <- c("response strength gamma" = "0.15", "status period q" = "3 years",
  "target alpha" = "0.972", "lambda up" = "1", "lambda down" = "2",
  "slope offset X" = "-0.0056", "maximum TAC increase" = "0.10",
  "maximum TAC decrease" = "0.10", "combination parameter mu" = "0.963")
for (s in names(controls)) expect(id, "management_procedure", paste("MP", s), controls[[s]])
expect(id, "management_procedure", "exceptional circumstances 2026", "not occurring")

# DFO 2026/022, pp. 3-5.
id <- "dfo_yellowtail_flounder_4t_2025"
expect(id, "reference_points", "limit_reference_point", "25800 t")
expect(id, "M", "process", "Time-varying, age-dependent natural mortality; summary groups are ages 4-7, 8-9 and 10+.")

# DFO 2026/015, pp. 3-4. Acoustic data ended a year before bottom trawls.
id <- "dfo_western_component_pollock_2025_hcr_update"
expect(id, "survey", "updated_series", "Bottom trawl through 2025; acoustic through 2024.")
expect(id, "HCR", "reference_points", "LRP=14350 t; USR=22960 t; removal reference=0.187.")

# NAFO SCR 21/035, p. 6, ADAPT calibration.
id <- "nafo_american_plaice_3lno_2021"
expect(id, "population", "assessment_ages", "Ages 5-14 and terminal age 15+")
expect(id, "mortality", "fixed_natural_mortality", "M=0.2 year^-1 except M=0.53 year^-1 in 1989-1996, all modeled ages")

# NAFO SCR 21/031, p. 4, ADAPT constraints.
id <- "nafo_cod_3no_2021"
expect(id, "catch", "catch_at_age_error", "The report specifies no catch-at-age observation error.")
expect(id, "mortality", "oldest_age_fishing_mortality", "F at age 12 was set equal to average F for ages 6-9 in 1959-1993.")

# NAFO SCS 24/16, section 7.e, p. 158, XSA specifications.
id <- "nafo_redfish_3m_2024"
expect(id, "population", "assessment_ages", "4-19+")
expect(id, "index", "catchability", "Catchability is independent of stock size; age-independent for ages 16 and older")
expect(id, "population", "time_weighting", "No tapered time weights")
expect(id, "population", "minimum_standard_error", "0.5")
message("Atlantic model settings checked for 11 assessments.")

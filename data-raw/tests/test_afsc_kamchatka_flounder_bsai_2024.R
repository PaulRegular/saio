# Bryan et al. 2024, BSAI SAFE Chapter 7. Check only the current assessment columns.
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
ids <- "afsc_kamchatka_flounder_bsai_2024"
a <- read("assessments", ids, "assessment_id")
assumptions <- read("assumptions", ids, "assessment_id")
inputs <- read("inputs", ids, "assessment_id")
outputs <- read("outputs", ids, "assessment_id")
years <- 1991:2024
stopifnot(nrow(a) == 1L, a$is_current, a$is_applied, a$assessment_year == 2024,
  a$model_version == "16.0b", a$terminal_year == 2024, a$estimate_terminal_year == 2024,
  a$inputs_status == "partial", a$outputs_status == "partial",
  grepl("BSAIkamchatka.pdf", a$assessment_url, fixed = TRUE))

fish <- subset(inputs, measure == "catch_biomass")
lengths <- subset(inputs, measure == "composition_sample_count")
stopifnot(all(fish$year == years), all(fish$unit == "t"),
  all(fish$value[fish$year %in% c(1991, 2008:2010, 2024)] == c(1951, 7266, 12558, 20960, 4955)),
  nrow(lengths) == 22, sum(lengths$value) == 65221, sum(lengths$value[lengths$year == 2024]) == 5534,
  !any(inputs$type == "catch" & !is.na(inputs$age)))
check_index <- function(name, expected, first, last, cv) {
  x <- subset(inputs, survey == name & measure == "total_biomass")
  error <- subset(inputs, survey == name & measure == "biomass_index_cv")
  stopifnot(nrow(x) == length(expected), all(x$year == expected), all(x$unit == "t"),
    x$value[1] == first, tail(x$value, 1) == last, all(is.na(x$sampling_time)),
    all(error$year == expected), all(error$basis == "relative_scale"), tail(error$value, 1) == cv)
}
check_index("EBS_shelf", setdiff(years, 2020), 37511.2, 28362.09, 0.10)
check_index("EBS_slope", c(2002, 2004, 2008, 2010, 2012, 2016), 18745.4, 21471.16, 0.10)
check_index("Aleutian_Islands", c(1991, 1994, 1997, 2000, 2002, 2004, 2006,
  2010, 2012, 2014, 2016, 2018, 2022, 2024), 16262.6, 29725.77, 0.52)
bars <- subset(inputs, measure == "proportion_at_age")
stopifnot(nrow(bars) == 628, all(bars$source_type == "digitized"), all(bars$sample_size == 200),
  all(bars$basis == "proportion_numbers"), all(bars$unit == "proportion"),
  all(abs(tapply(bars$value, bars$observation_id, sum) - 1) < 0.007))
check_panel <- function(name, yr, age_at_peak, peak) {
  x <- subset(bars, survey == name & year == yr & sex == "female")
  stopifnot(nrow(x) > 0L, abs(x$value[x$age == age_at_peak] - peak) < 0.002)
}
check_panel("EBS_slope", 2002, 6, 0.111)
check_panel("EBS_slope", 2012, 10, 0.109)
check_panel("Aleutian_Islands", 2010, 7, 0.055)
check_panel("Aleutian_Islands", 2016, 2, 0.087)
check_panel("Aleutian_Islands", 2018, 6, 0.105)
check_panel("Aleutian_Islands", 2022, 5, 0.102)
m <- subset(inputs, type == "maturity")
w <- subset(inputs, type == "weight")
stopifnot(all(m$age == 2:25), all(m$sex == "female"),
  all(m$value == c(0, .01, .01, .02, .05, .10, .18, .31, .48, .66, .80, .89, .94, .97, .99, .99, rep(1, 8))),
  all(w$source_type == "reconstructed_source_input"), all(w$unit == "g"),
  all(abs(w$value[w$age %in% c(2, 25)] - c(52.164, 4328.669, 48.266, 2038.438)) < 0.001),
  sum(inputs$type == "M") == 48, all(inputs$value[inputs$type == "M"] == 0.11))

n <- subset(outputs, measure == "numbers_at_age")
ssb <- subset(outputs, measure == "SSB")
r <- subset(outputs, measure == "recruitment")
stopifnot(nrow(n) == 1632, all(n$unit == "million fish"), all(table(n$year, n$sex) == 24),
  all(n$value[n$year == 2024 & n$age == 18] == c(0, 1)),
  all(ssb$year == years), all(ssb$sex == "female"), all(ssb$unit == "t"),
  all(ssb$value[c(1, 34)] == c(73407, 45584)), ssb$lwr[34] == 39210, ssb$upr[34] == 52995,
  all(r$age == 2), all(r$unit == "thousand fish"), all(r$year == years),
  all(abs(tapply(n$value[n$age == 2], n$year[n$age == 2], sum) - r$value / 1000) <= 1),
  r$value[r$year == 2004] == 56833, r$value[34] == 15756, r$lwr[34] == 10779, r$upr[34] == 23031,
  all(outputs$value[outputs$measure == "total_biomass"][c(1, 34)] == c(156801, 108189)),
  tail(outputs$value[outputs$measure == "apical_F"], 1) == 0.06,
  tail(outputs$value[outputs$measure == "exploitation_rate"], 1) == 0.05,
  sum(outputs$measure == "rec_dev") == 57, sum(outputs$measure == "fmort_dev") == 34,
  any(assumptions$component == "q" & assumptions$survey == "EBS_slope" &
        grepl("0.18", assumptions$value, fixed = TRUE)))
q <- subset(outputs, measure == "q")
stopifnot(nrow(q) == 2, all(q$survey == c("EBS_shelf", "Aleutian_Islands")),
  all(q$value == c(1.08, .62)), all(q$se == c(.06, .07)))
scenarios <- subset(outputs, startsWith(measure, "projected_"))
stopifnot(all(dim(table(scenarios$year, scenarios$scenario)) == c(12, 7)),
  all(table(scenarios$year, scenarios$scenario) == 6), min(scenarios$year) == 2025,
  max(scenarios$year) == 2036,
  any(scenarios$scenario == "Scenario 1" & scenarios$measure == "projected_catch" &
        scenarios$year == 2025 & scenarios$value == 5773),
  any(scenarios$scenario == "Scenario 5" & scenarios$measure == "projected_SSB" &
        scenarios$year == 2036 & scenarios$value == 62730))

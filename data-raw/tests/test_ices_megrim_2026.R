# WGBIE 2026 (v2) sections 5.2 and 6.3, and the corresponding 2027 advice.
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
ids <- c("ices_megrim_north_7b_k8abd_2026", "ices_meg_27_8c9a_2026")
for (i in 1:2) {
  north <- i == 1L
  years <- if (north) 1984:2025 else 1986:2025
  a <- read("assessments", ids[i], "assessment_id")
  x <- read("inputs", ids[i], "assessment_id")
  z <- read("outputs", ids[i], "assessment_id")
  settings <- read("assumptions", ids[i], "assessment_id")
  stopifnot(nrow(a) == 1L, a$is_current, a$is_applied, a$terminal_year == 2025,
    a$estimate_terminal_year == 2026, a$assessment_year == 2026, a$model_family == "a4a",
    endsWith(a$data_url, c("26024", "22577")[i]), a$inputs_status == "partial")
  fishery <- subset(x, measure == "catch_biomass")
  n <- subset(x, measure == "numbers_at_age" & type == "catch")
  stopifnot(nrow(fishery) == length(years), all(fishery$unit == "t"), all(fishery$year == years),
    fishery$value[1] == c(18828, 705)[i], tail(fishery$value, 1) == c(8890, 356)[i],
    all(n$source_type == "digitized"), all(n$unit == "million fish"), all(n$basis == "numbers"),
    all(table(n$year, n$age) == 1), nrow(n) == c(252, 280)[i],
    all(x$value[x$type == "M"] == 0.2), sum(x$type == "M") == 7,
    !any(x$type %in% c("weight", "catch_weight")))
  history <- subset(z, year <= 2025)
  ssb <- subset(history, measure == "SSB")
  rec <- subset(history, measure == "recruitment")
  f <- subset(history, measure == "Fbar")
  stopifnot(all(ssb$year == years), all(ssb$unit == "t"), all(ssb$lwr < ssb$value & ssb$value < ssb$upr),
    all(rec$unit == "thousand fish"), all(rec$age == 1),
    all(f$age_group == c("3-6", "2-4")[i]), all(f$lwr < f$value & f$value < f$upr),
    abs(tail(ssb$value, 1) - c(44508, 5947.724554139)[i]) < 1e-6,
    abs(tail(f$value, 1) - c(.162, .051702567)[i]) < 1e-8,
    tail(history$value[history$measure == "expected_catch_biomass"], 1) == c(9429, 365.48)[i])
  if (north) {
    # Table 5.2.7 before masking and pooling. The two age grids differ.
    fr <- subset(x, survey == "G9527_G7212" & measure == "numbers_at_age")
    es <- subset(x, survey == "G5768" & measure == "numbers_at_age")
    stopifnot(nrow(fr) == 230L, all(fr$unit == "fish per 10 hours"),
      all(is.na(fr$value) == (fr$year == 2017)), all(fr$value[fr$year == 2025] ==
        c(36.64, 55.27, 68.05, 74.64, 46.60, 25.95, 6.96, 1.41, 0.67, 0.89)),
      nrow(es) == 200L, all(es$unit == "fish per 30 min"), es$value[1] == 17.7,
      all(es$value[es$year == 2025] == c(3.8, 4.3, 19.9, 37.4, 15.8, 8.4, 5.4, 2.7)),
      all(settings$value[settings$setting == "survey_interval"] == c("0.50-0.75", "0.75-1.00")),
      all(is.na(n$value) == (n$year %in% c(2000, 2021) & n$age == 1)),
      abs(n$value[n$year == 2004 & n$age == 3] - 54) < .5,
      abs(n$value[n$year == 2025 & n$age == 4] - 10) < .5,
      tail(rec$value, 1) == 158226, is.na(tail(rec$lwr, 1)), is.na(tail(rec$upr, 1)),
      tail(ssb$lwr, 1) == 31850, tail(ssb$upr, 1) == 62196)
  } else {
    d <- subset(x, measure == "discard_numbers_at_age")
    b <- subset(x, measure == "biomass_at_age")
    cv <- subset(x, measure == "discard_fraction_cv")
    survey <- subset(x, survey == "G2784" & measure == "numbers_at_age" & age == 1)
    stopifnot(nrow(d) == 280L, all(d$unit == "thousand fish"), !anyNA(d$value),
      all(d$value[d$year == 2025] == c(211, 355, 181, 83, 22, 2, 0)),
      d$value[d$year == 2011 & d$age == 2] == 2044, nrow(cv) == 27, sum(is.na(cv$value)) == 8,
      abs(cv$value[1] - 0.5083) < 1e-10, sum(is.na(n$value)) == 37, sum(is.na(b$value)) == 8,
      sum(d$value > 1000 * n$value + 50, na.rm = TRUE) == 5,
      abs(n$value[n$year == 1990 & n$age == 1] - 4.5) < .06,
      all(b$unit == "t"), all(b$source_type == "digitized"), all(b$basis == "biomass"),
      max(abs(tapply(b$value, b$year, sum, na.rm = TRUE) - fishery$value)) <= 42,
      all(x$value[x$type == "maturity"] == c(.06, .55, .96, 1, 1, 1, 1)),
      nrow(survey) == 43, all(is.na(survey$value) == (survey$year == 1987)),
      tail(survey$value, 1) == 8.99, abs(tail(rec$value, 1) - 11650.503220835) < 1e-7,
      abs(tail(ssb$lwr, 1) - 4298.930280024) < 1e-6, abs(tail(ssb$upr, 1) - 8228.890693179) < 1e-6)
    rec26 <- subset(z, measure == "recruitment" & year == 2026)
    stopifnot(nrow(rec26) == 2L, rec26$value[rec26$scenario == "intermediate_year"] == 4351,
      abs(rec26$value[rec26$scenario == "SAG_intermediate_year"] - 4030.178126768) < 1e-6)
  }
}

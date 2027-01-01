source("data-raw/scripts/shared/us_coastal_tables.R")

import_southern_drum <- function() {
  x <- coastal_tables("asmfc_red_drum_south", "Stock Synthesis", 2022,
                      "asmfc_red_drum_south/asmfc_red_drum_south_2024",
                      version = "3.30", kind = "Benchmark")
  tab <- x$table
  input <- x$input
  out <- x$output
  setting <- x$setting
  years <- 1981:2022
  fy <- "September-August, starting year. 2022 preliminary anchor, not used for status."
  inputs <- input("M", "natural_mortality_at_age", "per_year", .233, "per year",
                  "Tables 51, 67", age = 2, notes = "SS derives other ages from growth.")
  catches <- tab(230:231, years, 13)
  for (i in 0:2) {
    fleet <- c("SC_Recreational", "GA_Recreational", "FL_Recreational")[i+1]
    inputs <- rbind(inputs,
      input("catch", "landings_numbers", "numbers", catches[,2+4*i], "thousand fish", "Table 26",
            years, fleet = fleet, notes = fy),
      input("catch", "discard_numbers", "numbers", catches[,4+4*i], "thousand fish", "Table 26",
            years, fleet = fleet, notes = paste("Released alive before 8% mortality.", fy)))
  }
  # Table 58 selects seven of the ten indices in Table 31.
  indices <- x$sparse(235, 1986:2022,
    c(13,19,27,35,43,51,59,67,76,86,98,110,124,131,140,148,157,167,176,186))
  surveys <- c("SC_Rotenone", "SC_StopNet", "SC_Trammel", NA, NA, "SC_Longline_contemporary",
               "GA_GillNet", NA, "FL_21.3_HaulSeine", "FL_183_HaulSeine")
  dates <- c("October 15","July 1","July 1",NA,NA,"October 15","July 15",NA,"October 15","July 1")
  offsets <- c(1.5,10,10,NA,NA,1.5,10.5,NA,1.5,10)/12
  for (j in which(!is.na(surveys))) {
    p <- indices[,2*j - 1:0]
    keep <- !is.na(p[,1])
    stopifnot(identical(keep, !is.na(p[,2])))
    y <- (1986:2022)[keep]
    note <- paste(dates[j], "as fraction of fishing year using equal months.", fy)
    inputs <- rbind(inputs,
      input("index", if (j %in% c(1,7,9)) "recruitment_index" else "relative_abundance_index",
            "index_scale", p[keep,1], "relative to mean", "Tables 31 and 58",
            y, survey = surveys[j], notes = note, timing = offsets[j]),
      input("index", "log_index_sd", "log_scale", p[keep,2], "log scale", "Tables 31 and 58",
            y, survey = surveys[j], notes = note, timing = offsets[j]))
  }
  a <- tab(271, years, 23)
  s <- tab(272, years, 8)
  f <- tab(273, years, 8)
  stopifnot(max(abs(rowSums(a[,2:22])-a[,23])) <= 11)
  limits <- paste("Asymptotic 95% confidence interval.", fy)
  outputs <- rbind(
    out("population", "numbers_at_age", as.vector(a[,2:22]), "thousand fish", "Table 72",
        rep(years, 21), rep(0:20, each = 42), notes = paste("Start of year. Age 20 is 20+.", fy)),
    out("population", "total_numbers", a[,23], "thousand fish", "Table 72", years, notes = fy),
    out("recruitment", "recruitment", a[,2], "thousand fish", "Table 72", years, 0,
        notes = paste("Age-0 at start of year.", fy)),
    out("biomass", "SSB", s[,3], "tonnes", "Table 73", years, sex = "female",
        lwr = s[,2], upr = s[,4], notes = limits),
    out("biomass", "SSB_ratio_to_MSST", s[,6], "ratio", "Table 73", years, sex = "female",
        lwr = s[,5], upr = s[,7], notes = paste("Annual relative SSB, threshold = 1.", limits)),
    out("mortality", "fishing_mortality_at_age", f[,3], "per year", "Table 74", years, 2,
        lwr = f[,2], upr = f[,4], notes = limits),
    out("management", "spawning_potential_ratio", f[,6], "ratio", "Table 74", years,
        lwr = f[,5], upr = f[,7], notes = limits),
    out("parameter", "log_unfished_recruitment", 8.66822, "log thousand fish", "Table 67",
        NA, se = .07429, notes = "Estimated log R0. SE on log scale."))
  assumptions <- rbind(
    setting("population", "year", fy, "PDF pp. 80 and 163"),
    setting("population", "sex_age", "Combined sexes. Female SSB at 1:1 sex ratio. Maximum age 41, Table 72 pools ages 20+.", "Tables 51 and 72 and PDF p. 163"),
    setting("M", "schedule", "Age 2 fixed. SS calculates other ages by Lorenzen with estimated growth.", "PDF p. 163"),
    setting("biology", "maturity", "Female age at 50% 4.2 years, slope -1.546.", "Table 67"),
    setting("biology", "weight", "Final Wtlen coefficients 0.0000136 and 2.91963 differ from Table 51.", "Tables 51 and 67"),
    setting("recruitment", "relationship", "Beverton-Holt. Estimated log R0, fixed steepness 0.99 and sigma R 0.366875.", "Table 67"),
    setting("catch", "selectivity", "Double normal by length with derived age selection, time blocks on retention. 8% release mortality.", "Tables 57 and 59"),
    setting("index", "selectivity", "Recruitment indices FL 21.3 m and SC rotenone. GA gillnet age 0. Double normal by age for stop net, trammel and FL 183 m, by length with derived age for contemporary longline.", "Table 58"),
    setting("population", "likelihood", "Lognormal catch and indices, multinomial compositions.", "Tables 57-58"))
  x$assemble(assumptions, inputs, outputs,
    "Southern SS only. 2022 is preliminary and 2021 is the status year. Partial recovery including removals, indices, age-2 M, numbers at age, SSB, F and SPR. Age and length compositions remain unresolved.")
}
added <- import_southern_drum()

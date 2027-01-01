source("data-raw/scripts/shared/isc_report.R")

import_albacore <- function() {
  x <- isc_report("north_pacific_albacore", 2026, "3.30.24", 2024,
    "shared/isc_north_pacific_albacore", "shared/isc_north_pacific_albacore",
    "Thunnus alalunga", "North Pacific albacore", "Equator to 55 N, 120 E to 100 W", "North Pacific",
    "One ISC stock shared by WCPFC and IATTC. NOAA 11682 and DFO Pacific refer to the same stock.", "calendar_year")
  input <- x$input
  out <- x$output
  set <- x$setting
  cpue <- x$table(63, 1996:2024, 3)
  stopifnot(abs(mean(cpue[,3]) - .011) < .0005)
  m <- function(sex, adult) input("M", "natural_mortality_at_age", "per_year",
    c(1.36,.56,.45,rep(adult,13)), "per year", "Table 10.4 and PDF p. 10", age = 0:15, sex = sex,
    notes = "15+. Adult M follows the table and executive summary. PDF p. 39 differs.")
  inputs <- rbind(
    m("female",.48), m("male",.39),
    input("catch", "catch_biomass", "biomass", c(119121,39153,42402), "tonnes",
          "PDF p. 29", c(1999,2022,2024), fleet = "All nations", origin = "official_document",
          notes = "Reported totals. Quarterly fleet observations in different units remain unresolved."),
    input("maturity", "maturity_at_age", "proportion", c(.5,rep(1,10)), "proportion",
          "Table 10.4 and section 4.2.8", age = 5:15, sex = "female", season = "Q2",
          notes = "Only explicit ages in the schedule. 15 is the plus group."),
    input("index", "relative_abundance_index", "index_scale", cpue[,2], "fish per unit effort",
          "Table 10.2", cpue[,1], survey = "F10", season = "Q2",
          notes = "Japan longline Area 2, April to June. Exact within-quarter offset unresolved."),
    input("index", "abundance_index_cv", "relative_scale", cpue[,3], "ratio",
          "Table 10.2", cpue[,1], survey = "F10", season = "Q2",
          notes = "As printed before the additive adjustment of 0.189 in Table 10.10."))
  assumptions <- rbind(
    set("population", "structure", "Two sexes, 0-15+. Recruitment and spawning in April-June.", "PDF p. 37 and section 4.2.8"),
    set("biology", "growth", "Female and male L1 43.504 and 47.563 cm, Linf 106.57 and 119.15 cm, K 0.29763 and 0.20769.", "Table 10.4"),
    set("biology", "weight", "kg = a * cm^b. Q1-Q4 a = 8.7e-5, 3.9e-5, 2.1e-5, 2.8e-5, b = 2.67, 2.84, 2.99, 2.92.", "Table 10.4"),
    set("M", "age_schedule", "Table 10.4 and executive summary give 0.48 female and 0.39 male at ages 3+. Methods give 0.49 and 0.38.", "PDF pp. 10, 39 and 65"),
    set("recruitment", "relationship", "Beverton-Holt. Fixed steepness 0.9, sigma R 0.48, log R0 estimated, deviations 1994-2024.", "Table 10.4"),
    set("catch", "likelihood", "Quarterly catches in tonnes or thousands by fleet. Length compositions with fleet-specific weights.", "Tables 10.1 and 10.11"),
    set("index", "weight", "F10. Add 0.189 to each input CV to give a mean of 0.20.", "Table 10.10", survey = "F10"),
    set("q", "structure", "Analytical catchability for F10. Other indices in sensitivity analyses only.", "Tables 10.3, 10.4 and 10.10"),
    set("catch", "length_variance_adjustment",
        c(.275,.220,rep(.275,9),.241,.248,rep(.275,4),.123,.275,.275), "Table 10.11",
        fleet = paste0("F",c(1:4,9:12,17:26,29,34))))
  y <- 1994:2024
  b <- x$table(72,y,6)
  ref <- "Table 10.13"
  # PDF p. 11 prints bounds in millions for three large cohorts only.
  bounds <- function(millions) {
    v <- rep(NA_real_,length(y))
    v[y %in% c(2017,2019,2022)] <- millions*1000
    v
  }
  outputs <- rbind(
    out("biomass", "total_biomass", b[,2], "tonnes", ref, y, "Both sexes, ages 1+.", group = "1+", season = "Q1"),
    out("biomass", "SSB", b[,3], "tonnes", ref, y, "Quarter 2.", sex = "female", season = "Q2"),
    out("management", "SSB_threshold", b[,4], "tonnes", ref, y, "30% of dynamic unfished SSB.", sex = "female"),
    out("recruitment", "recruitment", b[,5], "thousand fish", "Table 10.13 and PDF p. 11", y,
        "95% bounds where printed, converted from million fish. Recent estimates uncertain.",
        age = 0, season = "Q2", lwr = bounds(c(215,187,93)), upr = bounds(c(381,396,536))),
    out("mortality", "fishing_intensity_percent_SPR", b[,6], "percent", ref, y,
        "As headed F%SPR. Caption says 1-SPR but the 2021-23 mean matches the reported 66% SPR."),
    out("biomass", "SSB_ratio_to_unfished", .60, "ratio", "Table 10.14 and PDF p. 12", 2024,
        "Ratio to dynamic unfished biomass with 95% confidence limits.", sex = "female", lwr = .38, upr = .83),
    out("parameter", "catchability", .008487, "index scale", "Table 10.10", NA,
        "Analytic estimate for the fitted F10 index.", survey = "F10"),
    out("parameter", "log_unfished_recruitment", 12.12, "log thousand fish", "Table 10.4", NA,
        "Maximum likelihood estimate."))
  x$assemble(assumptions, inputs, outputs,
    "ISC 2026 Annex 8. Shared NOAA and DFO stock. F10, life history and annual base outputs. Native files, quarterly fleet catches and compositions unresolved. Adult M differs between text and table.")
}
added <- import_albacore()

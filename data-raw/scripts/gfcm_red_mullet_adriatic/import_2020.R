source("data-raw/scripts/shared/gfcm_forms.R")
source("data-raw/scripts/shared/gfcm_age_tables.R")

adriatic_red_mullet <- function() {
  z <- gfcm_form("gfcm_red_mullet_adriatic", "MUT_GSA_17-18", "Mediterranean Sea",
                 2019L, "update", "a4a", "Selected separable F", reporting = 2020L)
  x <- z$lines(seq_along(z$pdf))
  years <- 2006:2019
  ages <- 0:4
  panel <- function(number, n = 5) saf_panel(x, paste("Table", number), years, n)
  weight <- panel("6.1.3-3")
  index <- panel("6.1.3-4")
  inputs <- rbind(
    z$matrix_input(panel("6.1.3-1"), years, ages, "catch", "Table 6.1.3-1",
                   notes = "Commercial catch including discards, age 4+."),
    z$input("catch", "catch_biomass", "biomass", years, NA, panel("6.1.3-2", 1)[,1],
            "t", "Table 6.1.3-2", fleet = "Total"),
    z$matrix_input(weight, years, ages, "catch_weight", "Table 6.1.3-3",
                   notes = "Shared catch and stock weights in kg."),
    z$matrix_input(index[, -1], years, 1:4, "index", "Table 6.1.3-4", "MEDITS", "fish/km2",
                   notes = "Age 0 excluded for tuning. The survey table labels the last age 4."),
    saf_biology(z, ages, c(.93564, .61635, .49473, .43316, .39752), c(0, 1, 1, 1, 1),
                "Table 2.2-3", "Table 2.2-2"))
  # Rounding of the printed weights does not explain all differences with the annual catch.
  totals <- panel("6.1.4-3")
  age_series <- function(tab, type, measure, unit) {
    z$output(type, measure, rep(years, each = 5), as.vector(t(panel(tab))), unit,
             paste("Table", tab), age = rep(ages, length(years)), notes = "Age 4+.")
  }
  ref <- "Table 6.1.4-3"
  outputs <- rbind(
    age_series("6.1.4-1", "population", "numbers_at_age", "thousand fish"),
    age_series("6.1.4-2", "mortality", "fishing_mortality_at_age", "yr-1"),
    z$output("mortality", "Fbar", years, totals[,1], "yr-1", ref, ages = "1-3"),
    z$output("recruitment", "recruitment", years, totals[,2], "thousand fish", ref, age = 0),
    z$output("biomass", "SSB", years, totals[,3], "t", ref, notes = "Mid-year."),
    z$output("catch", "catch_biomass", years, totals[,4], "t", ref),
    z$output("biomass", "total_biomass", years, totals[,5], "t", ref, notes = "Mid-year."))
  a <- z$assumption
  assumptions <- rbind(
    a("catch", "age_slicing", "Sex-specific age slicing, pooled sexes. Age 4+.", "Sections 3.2, 6.1.3"),
    a("catch", "SOP", "Annual sum of products adjustments reported separately.", "Table 3.2-9"),
    a("biology", "spawning", "0.5 of annual F and M before spawning.", "Section 6.1.3"),
    a("M", "schedule", "Fixed Chen and Watanabe mortality by age.", "Section 2.2"),
    a("index", "timing", "Variable survey dates, age zero excluded.", "Figure 4.1-1 and section 6.1.3", "MEDITS"),
    a("q", "grouping", "Age smooth with a break in 2012.", "Section 6.1.3", "MEDITS"),
    a("F", "formula", "Additive age (capped at 2) and year smooths. Fbar ages 1-3.", "Section 6.1.3"),
    a("recruitment", "model", "Geometric mean with CV 0.2.", "Section 6.1.3"))
  gfcm_records(z, inputs, outputs, assumptions)
}
added <- adriatic_red_mullet()

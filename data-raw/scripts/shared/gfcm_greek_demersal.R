source("data-raw/scripts/shared/gfcm_forms.R")
source("data-raw/scripts/shared/gfcm_age_tables.R")

greek_demersal <- function(stock, code) {
  z <- gfcm_form(stock, code, "Mediterranean Sea", 2019L, "update", "a4a",
                 "2003-2019", reporting = 2020L)
  x <- z$lines(seq_along(z$pdf))
  hake <- startsWith(code, "HKE")
  ages <- if (hake) 0:5 else 1:5
  years <- 2003:2019
  table6 <- function(no, n) saf_panel(x, paste0("Table 6.1.", no), years, n)
  # Use the assessment input vector. The biology section differs for older hake.
  mortality <- scan(text = sub("^M ", "", grep("^M [01][.]", x, value = TRUE)), quiet = TRUE)
  maturity <- if (hake) c(0, .19, .86, 1, 1, 1) else c(.72, .89, .98, 1, 1)
  number <- table6("2.3", length(ages))
  total <- table6("1.2", 1)
  inputs <- rbind(
    z$matrix_input(number, years, ages, "catch", "Table 6.1.2.3",
                   unit = "reported numbers (multiplier unresolved)",
                   notes = "Age-sliced catch. Age 5+. No scaling applied."),
    z$input("catch", "catch_biomass", "biomass", years, NA, total[,1], "t",
            "Table 6.1.1.2", fleet = "Total", notes = "Catch after sum-of-products correction."),
    saf_biology(z, ages, mortality, maturity, "Section 6.1.1", "Sections 2.2 and 6.1.1"))
  estimates <- table6("2.1", 4)
  f <- table6("2.2", length(ages))
  label <- "Table 6.1.2.1"
  outputs <- rbind(
    z$output("mortality", "fishing_mortality_at_age", rep(years, each = length(ages)),
             as.vector(t(f)), "yr-1", "Table 6.1.2.2", age = rep(ages, length(years))),
    z$output("recruitment", "recruitment", years, estimates[,1],
             "reported numbers (multiplier unresolved)", label,
             notes = "Printed scale. Forecast narrative is insufficient to establish the multiplier."),
    z$output("biomass", "SSB", years, estimates[,2], "t", label),
    z$output("catch", "catch_biomass", years, estimates[,3], "t", label),
    z$output("mortality", "Fbar", years, estimates[,4], "yr-1", label, ages = "1-3"))
  a <- z$assumption
  assumptions <- rbind(
    a("population", "ages", paste(min(ages), "to 5+"), "Section 6.1"),
    a("M", "schedule", "Fixed, combined sexes.", "Section 6.1.1"),
    a("catch", "method", "Catch numbers from age slicing. Retain published gaps.", "Section 6.1.1"),
    a("F", "summary", "Fbar ages 1-3.", "Section 6.1"),
    a("index", "timing", "unknown", "Section 4.1", "MEDITS"))
  gfcm_records(z, inputs, outputs, assumptions)
}

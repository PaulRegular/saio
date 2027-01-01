source("data-raw/scripts/shared/gfcm_forms.R")
source("data-raw/scripts/shared/gfcm_age_tables.R")

black_sea_horse_mackerel <- function() {
  z <- gfcm_form("gfcm_horse_mackerel_black_sea", "HMM_GSA_29", "Black Sea", 2020L,
                 "update", "XSA", "Final XSA, precautionary advice", reference = "2018-2019-2020")
  x <- z$lines(seq_along(z$pdf))
  years <- 2005:2020
  ages <- 0:6
  panel <- function(no) saf_panel(x, paste("Table", no), years, 7)
  landed <- panel("3.2-1:")
  weights <- panel("6.1.3-2:")
  cpue <- panel("6.1.4-1:")
  stopifnot(all(cpue[,1] == cpue[,7]), sum(is.na(weights)) == 6)
  wt <- z$matrix_input(weights, years, ages, "catch_weight", "Table 6.1.3-2")
  inputs <- rbind(
    z$input("catch", "landings_biomass", "biomass", years, NA, landed[,7], "t",
            "Table 3.2-1", fleet = "Total"),
    z$matrix_input(panel("6.1.3-1:"), years, ages, "catch", "Table 6.1.3-1",
                   notes = "Printed numbers before sum-of-products correction. XSA groups ages 5+."),
    wt[!is.na(wt$value), ],
    z$matrix_input(cpue, years, ages, "index", "Table 6.1.4-1", "Turkey commercial CPUE",
       "native index", notes = paste("The caption ends in 2017. Rows continue to 2020.",
          "Age 6 repeats age 0. The index uses the catch age composition.")),
    saf_biology(z, ages, c(1.589, .838, .63, .5, .43, .4, .36), c(0, .8, rep(1, 5)),
                "Table 6.1.3-4", "Table 6.1.3-3"))
  ref <- "Table 8-1 and Figure 6.1.7.5"
  stopifnot(any(grepl("1.17854", x, fixed = TRUE)), any(grepl("7622852", x, fixed = TRUE)),
            any(grepl("16848", x, fixed = TRUE)))
  outputs <- rbind(
    z$output("mortality", "Fbar", 2020, 1.17854, "yr-1", ref, ages = "1-4",
             notes = "Current fishing mortality, distinct from the three-year exploitation statistic."),
    z$output("biomass", "SSB", 2020, 16848, "t", ref),
    z$output("recruitment", "recruitment", 2020, 7622852, "thousand fish", ref))
  # The terminal table takes precedence over the plotted endpoints.
  px <- read.csv("data-raw/provenance/gfcm_horse_mackerel_black_sea_2021/transcriptions/figure_pixels.csv")
  ssb <- round((253 - px$SSB) * 800 / 116) * 100
  rec <- round((124.5 - px$R) * 150 / 90) * 100000
  f <- round((511.5 - px$Fbar) * 4 / 115.5, 2)
  estimated_catch <- round((382.5 - px$catch) * 200 / 82) * 100
  stopifnot(identical(px$year, years), abs(ssb[16] - 16848) < 600,
            abs(rec[16] - 7622852) < 250000, abs(f[16] - 1.17854) < .05)
  ref <- "Figure 6.1.7.5"
  outputs <- rbind(outputs,
    z$output("biomass", "SSB", years[-16], ssb[-16], "t", ref, source = "digitized"),
    z$output("recruitment", "recruitment", years[-16], rec[-16], "thousand fish", ref,
             source = "digitized"),
    z$output("mortality", "Fbar", years[-16], f[-16], "yr-1", ref, ages = "1-4", source = "digitized"),
    z$output("catch", "catch_biomass", years, estimated_catch, "t", ref,
             notes = "Plotted model catch differs from country landings.", source = "digitized"))
  a <- z$assumption
  assumptions <- rbind(
    a("population", "ages", "XSA plus group 5, Fbar ages 1 to 4.", "Table 6.1.5-1"),
    a("M", "schedule", "Fixed Gislason mortality at age.", "Table 6.1.3-4"),
    a("catch", "SOP", "Raised to annual official landings.", "Table 6.1.3-5"),
    a("index", "dependence", "Nominal Turkish CPUE uses fishery catch proportions.", "Section 6.1.8"),
    a("index", "timing", "unknown", "Section 6.1.4"),
    a("model", "advice", "Precautionary given retrospective and data issues.", "Section 8"))
  gfcm_records(z, inputs, outputs, assumptions)
}
added <- black_sea_horse_mackerel()

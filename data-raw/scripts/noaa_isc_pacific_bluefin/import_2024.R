source("data-raw/scripts/shared/isc_report.R")

pacific_catch <- function(p) {
  # Printed figures are right aligned. Match by fleet column and quarter.
  head <- p$y[p$text == "Fleet"][1]
  h <- p[p$y == head & grepl("^[0-9]+$",p$text),]
  h <- h[order(h$x),]
  stopifnot(identical(as.integer(h$text),c(1:6,8:9,11:13,15:21,24L,7L,10L,14L,22L,23L,25L,26L)))
  p <- p[p$y > head & p$x < 757,]
  rows <- p[p$x < 110 & grepl("^\\d{4}$",p$text),]
  rows <- rows[order(rows$y),]
  stopifnot(nrow(rows)==40)
  q <- p[p$x > 110 & p$x < 133,]
  stopifnot(all(as.integer(q$text[order(q$y)]) == rep(1:4,10)))
  z <- p[p$x >= 133 & p$y <= max(rows$y)+2,]
  dx <- abs(outer(z$x + z$width, h$x+h$width, "-"))
  dy <- abs(outer(z$y, rows$y, "-"))
  i <- max.col(-dy, ties.method="first")
  j <- max.col(-dx, ties.method="first")
  stopifnot(!anyDuplicated(cbind(i,j)), max(apply(dx,1,min))<9,
            max(apply(dy,1,min))<3, all(grepl("^[0-9.]+$",z$text)))
  data.frame(year = as.integer(rows$text[i]), season = (i-1)%%4+1,
             fleet = as.integer(h$text[j]), value = as.numeric(z$text))
}

import_bluefin <- function() {
  x <- isc_report("noaa_isc_pacific_bluefin", 2024, "3.30.22", 2022,
    "noaa_pacific_bluefin_2024", "noaa_pacific_bluefin_2024/source_material",
    "Thunnus orientalis", "Pacific bluefin tuna", "Pacific-wide ISC stock", "North Pacific",
    "Single trans-Pacific unit assessed by ISC/PBFWG, NOAA Stock SMART 11687.", "model_year")
  input <- x$input
  out <- x$output
  set <- x$setting
  age <- 0:20
  bio <- x$table(97, age, 5)
  inputs <- rbind(
    input("M", "natural_mortality_at_age", "per_year", c(1.6,.386,rep(.25,19)), "per year",
          "Section 4.2.5", age = age, origin = "official_document"),
    input("maturity", "maturity_at_age", "proportion", c(0,0,0,.2,.5,rep(1,16)), "proportion",
          "Section 4.2.6", age = age, timing = .75, notes = "April 1.", origin = "official_document"),
    input("weight", "weight_at_age", "kg_per_fish", bio[,5], "kg", "Table 2-1", age = age,
          notes = "July 1, from the fixed growth and weight curves. Rounded by the source."),
    input("biology", "growth_length_at_age", "native_covariate", bio[,2], "cm", "Table 2-1", age = age,
          notes = "July 1, derived from the fixed growth curve."))

  z <- do.call(rbind, lapply(x$words()[102:105], pacific_catch))
  stopifnot(!anyDuplicated(z[,1:3]), setequal(z$year,1983:2022), nrow(z) == 1832)
  z <- z[order(z$fleet,z$year,z$season),]
  number <- z$fleet %in% c(7,10,14,22,23,25,26)
  inputs <- rbind(inputs,
    input("catch", paste0(ifelse(z$fleet >= 24, "discard_", "catch_"), ifelse(number, "numbers","biomass")),
      ifelse(number,"numbers","biomass"), z$value, ifelse(number,"thousand fish","tonnes"),
      "Tables 3-1 and 3-3", year = z$year, fleet = paste0("F", z$fleet), season = paste0("Q",z$season),
      notes = "Fishing quarter starting July. Omit blanks, retain printed zeros."))

  # The CPUE tables are images. Use only years confirmed in section 4.3.2.2.
  series <- function(code, years, cpue) {
    stopifnot(length(years) == length(cpue))
    rbind(
      input("index", "relative_abundance_index", "index_scale", cpue,
            "standardized CPUE", "Tables 3-4a and 3-5", years, survey = code),
      input("index", "abundance_index_cv", "relative_scale", .2, "ratio",
            "Table 3-6", years, survey = code))
  }
  inputs <- rbind(inputs,
    series("S1",1993:2019,c(2.29,1.67,2.03,2.09,1.93,1.49,1.06,.77,.92,1.40,1.50,1.53,.88,.96,
                          .60,.35,.22,.18,.14,.30,.30,.38,.40,.65,.66,.90,1.38)),
    series("S2",1983:1992,c(.36,.39,.36,.42,.42,.48,.73,.73,1.17,1.26)),
    series("S3",1983:2010,c(.91,.92,.86,.98,.71,.82,.65,1.27,1.32,.58,.48,2,1.09,1.60,.94,.82,
                          1.51,1.14,1.15,.74,.64,1.28,1.41,.73,1.41,1.44,1.14,1.11)),
    series("S5",2002:2022,c(1.70,1.65,1.14,1.38,1.04,.85,.73,.41,.33,.25,.30,.55,.55,.54,.69,
                          .66,.64,1.31,1.54,2.26,2.47)))
  assumptions <- rbind(
    set("population", "structure", "July to June, labelled by starting year. Ages 0–20+.", "Section 4.2 and Table 1-1"),
    set("biology", "growth", "Fixed von Bertalanffy K 0.188, 19.05 cm at 0 and 118.57 at 3. kg = 1.7117e-5 * cm^3.0382.", "Section 4.2"),
    set("biology", "spawning", "April 1, fishing month 10. Recruitment in July.", "Section 4.2.6"),
    set("recruitment", "curve", "Beverton-Holt with h 0.999 and log SD 0.6. Deviations 1982–2021.", "Section 4.2.6"),
    set("catch", "likelihood", "Log SE 0.1 except 0.3 for unaccounted mortality fleets. Size likelihood uses fleet-specific effective samples.", "PDF p. 59"),
    set("catch", "mean_adjusted_length_N",
        c(9.4,8.9,12.1,3.8,12.5,10.9,4.8,10.1,9.2,17.1,12.9,7.9,6,6.5,7,8.4,6.5,10.6,14.3),
        "Table 5-1", fleet = paste0("F",c(1:13,16:18,20:22))),
    set("index", "selectivity",
        c("Japan coastal longline, F1","Japan offshore and distant longline, F1",
          "Japan troll, F12","Taiwan longline south, F3"),
        "Table 3-4a and sections 4.3.2.2–4.3.3", notes = "Time-constant q by index.",
        survey = c("S1","S2","S3","S5")))
  y <- 1983:2022
  b <- x$table(12, y, 6)
  ref <- "Executive summary Table 1 (Table 5-2)"
  fy <- "Fishing year starting July 1."
  outputs <- rbind(
    out("biomass", "total_biomass", b[,2], "tonnes", ref, y, fy),
    out("biomass", "SSB", b[,3], "tonnes", ref, y, fy),
    out("recruitment", "recruitment", b[,4], "thousand fish", ref, y, fy, age = 0),
    out("management", "spawning_potential_ratio", b[,5], "percent", ref, y, fy),
    out("biomass", "SSB_ratio_to_unfished", b[,6], "percent", ref, y, fy))
  x$assemble(assumptions, inputs, outputs,
    "ISC Annex 13. FY 2022 ends June 2023. Original quarterly fleet totals, CPUE and biology. No observed age series. Composition cells, uncertainty and full model files unresolved.")
}
added <- import_bluefin()

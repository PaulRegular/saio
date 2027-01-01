source("data-raw/scripts/shared/us_coastal_tables.R")

import_flounder <- function() {
  stock <- "ncdmf_southern_flounder_south_atlantic"
  x <- coastal_tables(stock, "ASAP", 2017, file.path(stock, paste0(stock, "_2019")),
                      framework = 2018, version = "3.0.17")
  tab <- x$table
  input <- x$input
  out <- x$output
  setting <- x$setting
  years <- 1989:2017
  age <- 1:4
  inputs <- rbind(
    input("weight", "weight_at_age", "kg_per_fish", c(.281,.667,1.206,1.984), "kg",
          "PDF p. 59, Figure 3.24", age = age, notes = "January 1 stock weights. Age 4 is 4+."),
    input("weight", "spawning_weight_at_age", "kg_per_fish", c(.311,.728,1.303,2.046), "kg",
          "PDF p. 59, Figure 3.25", age = age, sex = "female", notes = "January 1 female weights."),
    input("M", "natural_mortality_at_age", "per_year", c(.81,.53,.42,.36), "per year",
          "Table 3.6", age = age),
    input("maturity", "maturity_at_age", "proportion", c(.03,.44,.76,1), "proportion",
          "Table 3.7", age = age, sex = "female", notes = "Before multiplying by proportion female."),
    input("biology", "proportion_female_at_age", "proportion", c(.79,.84,.93,.96), "proportion",
          "Table 3.8", age = age)
  )

  # Source totals before the age-0 subtraction. Do not substitute these for fitted age 1+ biomass.
  comm <- tab(88, years, 3)
  rec <- tab(100, years, 3)
  trawl <- tab(92, years, 2)
  note <- "Source total before conversion to age 1+ weight in ASAP (PDF p. 59)."
  inputs <- rbind(inputs,
    input("catch", "landings_biomass", "biomass", comm[,2], "tonnes", "Table 2.2",
          years, fleet = "Commercial", notes = note),
    input("catch", "discard_numbers", "numbers", comm[,3], "thousand fish", "Table 2.2",
          years, fleet = "Commercial", notes = paste("Dead discards.", note)),
    input("catch", "landings_numbers", "numbers", rec[,2], "thousand fish", "Table 2.14",
          years, fleet = "Recreational", notes = note),
    input("catch", "discard_numbers", "numbers", rec[,3], "thousand fish", "Table 2.14",
          years, fleet = "Recreational", notes = paste("Dead discards.", note)),
    input("catch", "discard_numbers", "numbers", trawl[,2], "fish", "Table 2.6",
          years, fleet = "Shrimp trawl", notes = paste("100% discard mortality.", note))
  )
  # Retain the observation year in the index tables. The CV table uses model years.
  yoy <- x$sparse(102, years, c(12,23,33,45,55,67))
  adult <- x$sparse(104, years, c(9,21,29,39,49,58,69,78,90,100))
  cv <- x$sparse(115, years, c(11,22,34,42,51,63,75,84))
  names <- c("NC120","SC electrofishing","FL trawl age 0","NC915","SC trammel net",
             "GA trawl","FL trawl adult","SEAMAP")
  for (i in 1:8) {
    z <- cbind(yoy, adult)[,2*i - 1:0]
    stopifnot(identical(is.na(z[,1]), is.na(z[,2])))
    use <- !is.na(z[,1])
    young <- i <= 3
    ref <- if (young) "Table 2.16" else "Table 2.18"
    note <- if (young) "Age-0 survey in collection year. ASAP advances it to age 1 next January." else "Adult index."
    inputs <- rbind(inputs,
      input("index", if (young) "recruitment_index" else "relative_abundance_index",
            "index_scale", z[use,1], "standardized index", ref, years[use], survey = names[i], notes = note),
      input("index", "index_sd", "index_scale", z[use,2], "reported SE", ref, years[use],
            survey = names[i], notes = "Published index SE. Table 3.10 provides model CV separately."))
  }
  # The displayed first year of the NC120 model CV precedes the first tabulated age-0 survey by one model year.
  cv_settings <- function(m, series, ref, key, component) do.call(rbind, lapply(seq_along(series), function(i) {
    v <- m[,i]
    use <- !is.na(v)
    setting(component, key, paste(paste(years[use], v[use], sep = "="), collapse = ", "), ref,
            notes = "Model year and published value. Blank cells omitted.",
            fleet = if (component == "catch") series[i] else NA,
            survey = if (component == "index") series[i] else NA)
  }))
  fleet <- c("Commercial", "Recreational", "Shrimp trawl")
  assumptions <- rbind(
    setting("population", "structure", "1989-2017. Ages 1-4+ combined sexes. January 1 female SSB, maturity times female proportion.", "PDF pp. 56-60"),
    setting("catch", "discards", "Release mortality 0.23 commercial, 0.09 recreational and 1 shrimp. Age 0 removed before fitting. Combined proportions from 1991.", "PDF pp. 58-59"),
    setting("index", "timing", "Age-0 indices enter as age-1 in January of the next year. Adult offsets unresolved.", "PDF p. 57"),
    setting("q", "time_variation", "Random walks by index, deviation CV 0.1.", "PDF p. 57 and Table 3.13"),
    setting("recruitment", "relationship", "Beverton-Holt with estimated steepness and R0. Lognormal deviations. CV 0.658 in text, rounded 0.7 in Table 3.13, lambda 0.6.", "PDF p. 60 and Table 3.13"),
    setting("population", "likelihood", "Lognormal survey likelihoods and multinomial age compositions. Initial N deviation lambda 0.5 and CV 0.9.", "PDF p. 61 and Table 3.13"),
    cv_settings(tab(114,years,4)[,-1], fleet, "Table 3.9", "removals_cv", "catch"),
    cv_settings(cv, names, "Table 3.10", "index_cv", "index"),
    cv_settings(tab(116,years,4)[,-1], fleet, "Table 3.11", "age_ess", "catch"),
    cv_settings(tab(117,years,6)[,-1], names[4:8], "Table 3.12", "age_ess", "index")
  )
  b <- tab(122, years, 5)
  spr <- tab(123, years, 2)
  f <- tab(124, years, 3)
  sd <- "Reported base model standard deviation on natural scale."
  outputs <- rbind(
    out("recruitment", "recruitment", b[,2], "thousand fish", "Table 3.17", years, 1, notes = sd, se = b[,3]),
    out("biomass", "SSB", b[,4], "tonnes", "Table 3.17", years, notes = sd, sex = "female", se = b[,5]),
    out("management", "spawning_potential_ratio", spr[,2], "ratio", "Table 3.18", years),
    out("mortality", "Fbar", f[,2], "per year", "Table 3.19", years,
        group = "2-4", se = f[,3], notes = paste("Numbers-weighted.", sd)))
  x$assemble(assumptions, inputs, outputs,
    "2019 ASAP update. NC declined the 2024 update for management. Partial recovery. Fleet source totals precede subtraction of age 0. Compositions and annual fleet weights remain unresolved.")
}
added <- import_flounder()

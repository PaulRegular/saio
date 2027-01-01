import_snook <- function(coast) {
  atl <- coast == "Atlantic"
  i <- as.integer(!atl)
  x <- coastal_tables(paste0("fwc_common_snook_", tolower(coast)), "ASAP", 2019,
                      "shared/fwc_common_snook_2020", region = paste("Florida", coast))
  tab <- x$table
  input <- x$input
  out <- x$output
  setting <- x$setting
  years <- 1986:2019
  # Numbers are source precursors. The likelihood used weights of removals.
  removals <- tab(59+i, years, 5)
  # Strip percent signs in the table reader. The middle two columns are fish counts.
  retained <- tab(57+i, years, 9)
  stopifnot(max(abs(retained[,2] + removals[,3] - removals[,4])) <= 1)
  fleet <- "Recreational"
  inputs <- rbind(
    input("catch", "landings_numbers", "numbers", retained[,2], "fish", "Table 3.1",
          years, fleet = fleet, notes = "MRIP landings. Model uses weight in tonnes."),
    input("catch", "discard_numbers", "numbers", removals[,3], "fish", "Table 3.2",
          years, fleet = fleet, notes = "Dead releases only, 2.13% mortality. Model uses weight in tonnes.")
  )
  index <- function(page, start, name, ref, unit, age = NA) {
    d <- tab(page, start:2019, 10)
    stopifnot(all(d[,4] <= d[,2]), all(d[,2] <= d[,8]))
    rbind(
      input("index", "relative_abundance_index", "index_scale", d[,2], unit, ref,
            d[,1], age = age, survey = name, notes = "Standardized mean before normalization by series mean."),
      input("index", "abundance_index_cv", "relative_scale", d[,3], "ratio", ref,
            d[,1], survey = name, notes = "Reported standardization CV.")
    )
  }
  inputs <- rbind(inputs,
    index(63+i, 1991, "MRIP", "Table 3.5", "standardized CPUE"),
    index(67+i, 1997, "FIM age 1", "Table 4.2", "standardized fish per set", 1),
    index(69+i, 1997-i, "FIM age 2+", "Table 4.3", "standardized fish per set"))
  if (!atl) inputs <- rbind(inputs, index(65, 1986, "ENP", "Table 3.6", "standardized CPUE"))

  # Do not attach MCMC bounds to base-run estimates.
  reported <- function(page, type, metric, unit, ref, age = NA) {
    a <- tab(page, years, 7)
    rbind(
      out(type, metric, a[,2], unit, ref, years, age, se = a[,3],
          notes = "Base ASAP. Reported SD is asymptotic SE on natural scale (section 5.3.2.7)."),
      out(type, metric, a[,5], unit, ref, years, age, scenario = "MCMC_median",
          lwr = a[,4], upr = a[,7], notes = "Posterior median and reported 95% bounds."),
      out(type, metric, a[,6], unit, ref, years, age, scenario = "MCMC_mean",
          notes = "Posterior mean. See MCMC_median for 95% bounds."))
  }
  b <- tab(76+i, years, 7)
  ssb <- tab(78+i, years, 7)
  stopifnot(all(b[,6:7] == ssb[,2:3]))
  precision <- "Natural-scale asymptotic SE. Base run, section 5.3.2.7."
  outputs <- rbind(
    reported(71+i, "mortality", "fishing_mortality_at_age", "per year", "Table 5.1", if (atl) 7 else 5),
    reported(74+i, "recruitment", "recruitment", "thousand fish", "Table 5.3", 1),
    reported(78+i, "biomass", "SSB", "tonnes", "Tables 5.4 and 5.5"),
    out("biomass", "total_biomass", b[,2], "tonnes", "Table 5.4", years, se = b[,3], notes = precision),
    out("biomass", "exploitable_biomass", b[,4], "tonnes", "Table 5.4", years, se = b[,5], notes = precision)
  )
  assumptions <- rbind(
    setting("population", "structure", "1986-2019, ages 1-12+, one recreational fleet", "pp. 21 and 27-28"),
    setting("M", "age_schedule", paste("Age-specific rates scaled to", if (atl) "0.20" else "0.25",
             "per year. Exact age vector unresolved."), "pp. 6 and 16"),
    setting("biology", "spawning_fraction", if (atl) "0.5" else "0.417", "Section 5.3.2.1"),
    setting("biology", "maturity", "Female proportion proxies mature females. Distinct weight matrices for January, spawning, retained and released fish.", "Section 5.3.2.1"),
    setting("catch", "selectivity", "One logistic curve for total catch, linked to MRIP CPUE.", "Sections 5.3.2.2-4"),
    setting("catch", "discards", "2.13% release mortality. Discard compositions in 1986, 1999 and 2002-19 only.", "pp. 18 and 28"),
    setting("index", "selectivity", paste("FIM recruitment fixed at 1, age 2+ dome-shaped.",
          if (!atl) "ENP logistic." else ""), "Section 5.3.2.4"),
    setting("index", "timing", "unknown", "Section 4.1", "Monthly sampling. Exact model offsets unresolved."),
    setting("index", "scale", "Normalized by series mean. Tables retain the unscaled standardized indices.", "Figure 5.1"),
    setting("recruitment", "curve", "Beverton-Holt with estimated steepness and stock recruitment scaler.", "PDF pp. 26 and 34"),
    setting("recruitment", "deviation_cv", if (atl) "0.658" else "0.25", "Section 5.3.2.5"),
    setting("population", "age_likelihood", "Multinomial, starting ESS from square roots of sample counts with iterative Francis reweighting.", "Section 5.3.2.5")
  )
  x$assemble(assumptions, inputs, outputs,
    "Partial ASAP import. MRIP counts precede the weight likelihood. Annual age proportions, weight matrices, exact age-specific biology and index offsets remain unresolved.")
}

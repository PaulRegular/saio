# Run from SAIO root after all four 2025 regional imports.
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
units <- c("mari", "lis", "nj_nyb", "dmv")
ids <- paste0("asmfc_tautog_", units, "_2025")
events <- read("assessments", ids, "assessment_id")
inputs <- read("inputs", ids, "assessment_id")
outputs <- read("outputs", ids, "assessment_id")
settings <- read("assumptions", ids, "assessment_id")
stopifnot(nrow(events) == 4L, all(events$terminal_year == 2024),
          all(events$model_family == "ASAP"), all(events$inputs_status == "partial"),
          any(grepl("LIS_VER22_RUN.dat", events$notes, fixed = TRUE)),
          any(grepl("MARI_RUN14.dat", events$notes, fixed = TRUE)),
          any(grepl("AUG29_KD_RAW.dat", events$notes, fixed = TRUE)),
          any(grepl("DMV_RUN_19_2025_Basic.dat", events$notes, fixed = TRUE)))

for (i in seq_along(ids)) {
  years <- c(1982, 1984, 1989, 1990)[i]:2024
  x <- subset(inputs, assessment_id == ids[i])
  y <- subset(outputs, assessment_id == ids[i])
  tab <- subset(y, scenario == "base" & source_type == "official_table")
  adj <- subset(y, scenario == "retrospectively_adjusted")
  stopifnot(nrow(adj) == 2L, all(adj$year == 2024),
            adj$value[adj$measure == "SSB"] == c(9572, 13718, 7900, 2687)[i],
            tab$value[tab$measure == "SSB" & tab$year == 2024] == c(5726, 9519, 5870, 4489)[i],
            tab$value[tab$measure == "recruitment" & tab$year == 2024] == c(.57, 5.21, 3.10, .92)[i],
            tab$value[tab$measure == "fishing_mortality_summary" & tab$year == 2024] == c(.53, .39, .50, .07)[i])
  n <- subset(y, measure == "numbers_at_age")
  stopifnot(nrow(n) == length(years) * 12, all(n$unit == "thousands"),
            all(n$source_type == "digitized"), all(n$age %in% 1:12))
  r <- subset(tab, measure == "recruitment")
  delta <- subset(n, age == 1)$value / 1000 - r$value
  if (units[i] == "lis") {
    stopifnot(all(n$scenario == "appendix_ver22"), setequal(years[abs(delta) > .007], 2014:2024))
  } else stopifnot(all(abs(delta) <= .007), all(n$scenario == "base"))

  totals <- subset(x, measure == "total_biomass")
  sectors <- subset(x, measure %in% c("landings_biomass", "discard_biomass"))
  sums <- tapply(sectors$value, sectors$year, sum)
  discrepancy <- abs(sums[as.character(totals$year)] - totals$value)
  if (i %in% c(1, 3)) {
    stopifnot(all(discrepancy < 1e-6), all(totals$source_type == "reconstructed_source_input"))
  } else {
    stopifnot(sum(discrepancy > 1, na.rm = TRUE) > 30, all(totals$source_type == "digitized"))
  }
  stopifnot(all(totals$unit == "tonnes"),
            totals$value[totals$year == 2024] == c(2129.9, 1625, 1513.2, 104.2)[i])
  life <- subset(x, type == "maturity")
  stopifnot(nrow(life) == 12, all(life$value == c(0, 0, .8, rep(1, 9))),
            all(subset(x, type == "M")$value == c(.16, .15, .15, .16)[i]))
  w <- subset(x, type %in% c("weight", "catch_weight"))
  stopifnot(nrow(w) == length(years) * 24, all(w$source_type == "digitized"),
            all(w$basis == "kg_per_fish"), all(w$value[w$type == "weight"] > 0))

  comp <- subset(x, measure == "proportion_at_age")
  stopifnot(all(comp$source_type == "digitized"), all(comp$basis == "proportion_numbers"),
            all(comp$age %in% 1:12), all(abs(tapply(comp$value, comp$observation_id, sum) - 1) < .004),
            setequal(comp$year[comp$type == "catch"],
                     list(1995:2024, setdiff(1984:2024, 2000), 1989:2024, 1990:2024)[[i]]))
}
idx <- subset(inputs, measure == "relative_abundance_index")
stopifnot(!any(idx$survey %in% c("MA trawl", "CT trawl") & idx$year == 2020),
          !any(idx$survey == "NJ trawl" & idx$year %in% 2020:2021),
          !any(inputs$survey == "NJ trawl" & inputs$measure == "proportion_at_age" &
                 inputs$year == 2024, na.rm = TRUE))
x <- subset(idx, survey == "MRIP" & assessment_id == ids[4] & year == 2024)
stopifnot(x$value == 3.3876, x$sample_size == 21, x$source_type == "official_table",
          as.numeric(subset(settings, setting == "applied_CV")$value) == .6)
message("ASMFC tautog 2025 source checks passed.")

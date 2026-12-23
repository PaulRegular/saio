source("data-raw/scripts/shared/read_curation_database.R")

database <- read_database("database", assessment_id = "ices_cod_west_greenland_inshore_2026")
x <- read_assessment("ices_cod_west_greenland_inshore_2026", database)
inputs <- x$inputs
outputs <- subset(x$outputs, source_type == "official_table")
states <- subset(x$outputs, source_type == "native_model")
source("data-raw/scripts/shared/pacific_tables.R")
source("data-raw/scripts/shared/ices_cod_states.R")
actual <- greenland_cod(x$assessment, head(x$assumptions, 12L), outputs)
# Check the observation mask and the small entries supplied to SAM in 2000.
removals <- subset(inputs, type == "catch")
small <- subset(removals, abs(value - 0.0001) < 1e-12)
stopifnot(all(removals$unit == "thousand fish"),
          sum(is.na(removals$value)) == 20L,
          sum(is.na(inputs$value[inputs$type == "index"])) == 30L,
          all(small$year == 2000), setequal(small$age, 9:10))
stopifnot(
  nrow(inputs) == nrow(actual$inputs),
  sum(inputs$type == "catch" & inputs$year == 2001) == 8L,
  all(inputs$sampling_time[inputs$type == "index" & inputs$survey == "GillnetSurveyIndex"] == .55),
  isTRUE(all.equal(inputs$year, actual$inputs$year)),
  isTRUE(all.equal(inputs$age, actual$inputs$age)),
  isTRUE(all.equal(inputs$sampling_time, actual$inputs$sampling_time)),
  all(inputs$source_reference == x$assessment$model_url),
  all(inputs$value[inputs$type == "M"] == 0.2),
  all(is.na(inputs$value[inputs$type == "catch" & inputs$year == 2001])),
  isTRUE(all.equal(inputs$value, actual$inputs$value)),
  isTRUE(all.equal(x$outputs$value, actual$outputs$value)),
  isTRUE(all.equal(x$outputs$se, actual$outputs$se)),
  isTRUE(all.equal(x$outputs$lwr, actual$outputs$lwr)),
  isTRUE(all.equal(x$outputs$upr, actual$outputs$upr)),
  sum(states$measure == "numbers_at_age") == 234L,
  sum(states$age_group == "9-10+", na.rm = TRUE) == 26L,
  all(states$lwr <= states$value & states$value <= states$upr)
)

stopifnot(
  x$stocks$stock_id == "ices_cod_west_greenland_inshore",
  x$stocks$authority_stock_id == "cod.21.1.isc",
  x$stocks$scientific_name == "Gadus morhua",
  x$stocks$ocean == "Northwest Atlantic",
  grepl("official advice in 2026", x$stocks$notes),
  x$assessment$assessment_year == 2026L,
  x$assessment$terminal_year == 2025L,
  x$assessment$estimate_terminal_year == 2025L,
  x$assessment$model_family == "SAM",
  grepl("NWWG26_N-WISC_v1", x$assessment$model_version),
  x$assessment$is_current,
  x$assessment$is_applied,
  all(x$assessment[c("assumptions_status", "inputs_status", "outputs_status")] == "partial"),
  nrow(x$assumptions) == 23L,
  nrow(outputs) == 103L,
  all(outputs$source_type == "official_table"),
  all(grepl("Table 15.3.1", outputs$source_reference, fixed = TRUE))
)

ssb <- outputs[outputs$measure == "SSB", ]
recruitment <- outputs[outputs$measure == "recruitment", ]
fbar <- outputs[outputs$measure == "Fbar", ]
catch <- outputs[outputs$measure == "total_catch", ]

stopifnot(
  nrow(ssb) == 26L,
  identical(sort(unique(ssb$year)), 2000:2025),
  ssb$value[ssb$year == 2000L] == 178,
  ssb$lwr[ssb$year == 2000L] == 93,
  ssb$upr[ssb$year == 2000L] == 341,
  ssb$value[ssb$year == 2025L] == 10112,
  ssb$lwr[ssb$year == 2025L] == 6795,
  ssb$upr[ssb$year == 2025L] == 15049,
  all(ssb$unit == "tonnes"),
  all(is.na(ssb$se)),
  nrow(recruitment) == 26L,
  identical(sort(unique(recruitment$year)), 2000:2025),
  all(recruitment$age == 2L),
  recruitment$value[recruitment$year == 2025L] == 7294,
  recruitment$lwr[recruitment$year == 2025L] == 3722,
  recruitment$upr[recruitment$year == 2025L] == 14297,
  all(recruitment$unit == "thousand fish"),
  all(is.na(recruitment$se)),
  nrow(fbar) == 26L,
  identical(sort(unique(fbar$year)), 2000:2025),
  all(fbar$age_group == "5-8"),
  fbar$value[fbar$year == 2025L] == 0.78,
  fbar$lwr[fbar$year == 2025L] == 0.60,
  fbar$upr[fbar$year == 2025L] == 1.01,
  all(fbar$unit == "per year"),
  all(is.na(fbar$se)),
  nrow(catch) == 25L,
  identical(sort(unique(catch$year)), c(2000L, 2002L:2025L)),
  catch$value[catch$year == 2025L] == 6360,
  all(catch$unit == "tonnes"),
  all(catch$region == "N-WISC (NAFO Divisions 1A-1C)"),
  !any(outputs$measure %in% c("numbers_at_age", "fishing_mortality_at_age", "natural_mortality_at_age"))
)

assumptions <- x$assumptions
fixed_m <- assumptions[assumptions$setting == "natural_mortality", ]
survey_time <- assumptions[assumptions$setting == "sampling_time_fraction_year", ]
stopifnot(
  nrow(fixed_m) == 1L,
  fixed_m$value == "Fixed M = 0.2 per year for all ages",
  nrow(survey_time) == 1L,
  survey_time$value == "GillnetSurveyIndex 0.55"
)

candidate <- read.csv(
  "database/candidates.csv",
  stringsAsFactors = FALSE, check.names = FALSE
)
candidate <- candidate[candidate$candidate_id == "ICES:cod.21.1.isc", ]
review <- readLines(
  "data-raw/source_reviews/ices_greenland_cod_identity_2026.md"
)
stopifnot(
  nrow(candidate) == 1L,
  candidate$import_status == "partial",
  any(grepl("ICES SAG source-data page for assessment key 20951", review, fixed = TRUE)),
  any(grepl("no values were imputed", tolower(review), fixed = TRUE))
)

cat("West Greenland inshore cod partial source coverage, units, provenance, and reported outputs passed.\n")

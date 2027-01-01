id <- "pzja_spanish_mackerel_torres_strait_2023"
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables(Sys.getenv("SAIO_TEST_DATABASE", "database"))$read
assessment <- read("assessments", id, "assessment_id")
inputs <- read("inputs", id, "assessment_id")
outputs <- read("outputs", id, "assessment_id")
settings <- read("assumptions", id, "assessment_id")
stopifnot(nrow(assessment) == 1, assessment$inputs_status == "partial", assessment$outputs_status == "partial")

stopifnot(assessment$model_version == "3.30.22", assessment$terminal_year == 2023,
          grepl("13706", assessment$assessment_url), nrow(settings) == 13,
          nrow(inputs) == 119, nrow(outputs) == 251)
catch <- subset(inputs, measure == "total_biomass")
stopifnot(setequal(catch$year, c(1941, 1958, 1960, 1961, 1963, 1976:1978, 1980, 1990:2023)),
          all(catch$unit == "tonnes"), all(catch$source_type == "official_table"),
          all(catch$value[match(c(1941, 1990, 1993, 2006, 2023), catch$year)] == c(2, 231.2, 188.7, 300.8, 72.3)))
index <- subset(inputs, type == "index")
stopifnot(all(table(index$year, index$survey) == 1), setequal(index$year, 1990:2023),
          all(index$source_type == "digitized"), all(index$unit == "fish per operation-day"),
          abs(index$value[index$year == 2023 & index$survey == "Sunset without CT"] - 22.2) < .25,
          abs(index$value[index$year == 2023 & index$survey == "Sunset with CT"] - 28.7) < .25)
mature <- subset(inputs, measure == "maturity_at_age")
error <- subset(inputs, measure == "ageing_error_sd")
stopifnot(nrow(mature) == 2, all(mature$value == 0), setequal(mature$age, 0:1),
          all(table(error$age_error, error$age) == 1), setequal(error$age, c(1, 13)),
          error$value[error$age_error == 3 & error$age == 13] == .4453)
p <- subset(outputs, type == "parameter")
b <- subset(outputs, measure == "spawning_egg_production_ratio")
recent <- subset(b, year == 2023)
stopifnot(nrow(p) == 168, all(table(p$scenario) == 14), all(is.finite(as.numeric(p$se))),
          p$value[p$scenario == "analysis_1" & p$measure == "unfished_recruitment"] == .103,
          p$se[p$scenario == "analysis_1" & p$measure == "unfished_recruitment"] == .006,
          p$value[p$scenario == "analysis_7" & p$measure == "steepness"] == .665,
          setequal(b$year, 1941:2023), all(b$unit == "percent"), all(b$scenario == "analyses_1_12"),
          all(b$source_type[b$year < 2023] == "digitized"), all(is.na(b$lwr[b$year <= 1944])),
          abs(b$value[b$year == 2000] - 23) <= 1, recent$source_type == "official_table",
          recent$value == 41, recent$lwr == 21, recent$upr == 61)

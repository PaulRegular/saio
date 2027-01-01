id <- "qld_spotted_mackerel_east_coast_2018"
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables(Sys.getenv("SAIO_TEST_DATABASE", "database"))$read
assessment <- read("assessments", id, "assessment_id")
inputs <- read("inputs", id, "assessment_id")
outputs <- read("outputs", id, "assessment_id")
settings <- read("assumptions", id, "assessment_id")
stopifnot(nrow(assessment) == 1, assessment$inputs_status == "partial", assessment$outputs_status == "partial")

age <- subset(inputs, measure == "proportion_at_age")
catch <- subset(inputs, measure == "total_biomass")
index <- subset(inputs, type == "index")
ss <- subset(outputs, measure == "spawning_egg_production_ratio")
stopifnot(assessment$terminal_year == 2017, grepl("6758", assessment$assessment_url),
          nrow(settings) == 16, nrow(outputs) == 27,
          setequal(catch$year, 1989:2017), all(catch$fleet == "Queensland commercial"),
          all(catch$value[match(c(1989,2001,2017), catch$year)] == c(9.17,480.8,30.84)),
          nrow(age) > 120, all(age$source_type == "digitized"),
          all(age$value > 0), all(age$age <= 7), setequal(age$year, 2006:2017),
          max(abs(xtabs(value ~ year + fleet, age)-1)) < .055,
          abs(age$value[age$year == 2006 & age$age == 3 & age$fleet == "Commercial line"] - .63) <= .02,
          length(unique(index$survey)) == 6, nrow(index) > 150,
          all(index$value > .43 & index$value < 1.85), all(index$source_type == "digitized"),
          setequal(ss$scenario, paste0("analysis_", c(3:5,10:12,15:17))),
          all(outputs$year == 2017), all(outputs$unit == "ratio"),
          max(abs(range(ss$value) - c(.40, .65))) <= .02)

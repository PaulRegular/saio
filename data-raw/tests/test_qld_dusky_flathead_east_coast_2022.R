id <- "qld_dusky_flathead_east_coast_2022"
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables(Sys.getenv("SAIO_TEST_DATABASE", "database"))$read
assessment <- read("assessments", id, "assessment_id")
inputs <- read("inputs", id, "assessment_id")
outputs <- read("outputs", id, "assessment_id")
settings <- read("assumptions", id, "assessment_id")
stopifnot(nrow(assessment) == 1, assessment$inputs_status == "partial", assessment$outputs_status == "partial")

h <- subset(inputs, measure == "total_biomass")
index <- subset(inputs, type == "index")
m <- subset(inputs, measure == "maturity_at_age")
raw <- subset(inputs, measure == "composition_sample_count")
b <- subset(outputs, measure == "spawning_biomass_ratio")
stopifnot(assessment$model_version == "3.30.18.00", assessment$terminal_year == 2020,
          assessment$estimate_terminal_year == 2021, grepl("8875", assessment$assessment_url),
          nrow(inputs) == 399, nrow(outputs) == 20, nrow(settings) == 10,
          nrow(h) == 120, all(h$source_type == "digitized"),
          abs(mean(h$value[h$year >= 2016]) - 137) < 2, nrow(index) == 52,
          setequal(index$year[index$survey == "Com_Tunnel"], 1998:2016),
          all(index$unit == "kg/day"), nrow(m) == 17,
          all(m$value[order(m$age)] == c(0,0,0,.05,.35,.65,rep(1,11))),
          nrow(raw) == 210, sum(raw$value[raw$observation_id == "age"]) == 4485,
          setequal(raw$sex,c("U","F","M")),
          outputs$value[outputs$measure == "NatM_uniform_Mal_GP_1"] == 1.305,
          outputs$se[outputs$measure == "NatM_uniform_Mal_GP_1"] == .08,
          b$value[b$year == 2000] == .30, b$value[b$year == 2021] == .46)

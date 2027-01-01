id <- "qld_tailor_east_coast_2020"
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables(Sys.getenv("SAIO_TEST_DATABASE", "database"))$read
assessment <- read("assessments", id, "assessment_id")
inputs <- read("inputs", id, "assessment_id")
outputs <- read("outputs", id, "assessment_id")
settings <- read("assumptions", id, "assessment_id")
stopifnot(nrow(assessment) == 1, assessment$inputs_status == "partial", assessment$outputs_status == "partial")

harvest <- subset(inputs, measure == "total_biomass")
index <- subset(inputs, type == "index")
maturity <- subset(inputs, measure == "maturity_at_age")
ssb <- subset(outputs, measure == "spawning_biomass_ratio")
rd <- subset(outputs, measure == "recruitment_deviation")
stopifnot(assessment$model_family == "SAIGE", assessment$terminal_year == 2019,
          grepl("7870", assessment$assessment_url), nrow(settings) == 10,
          nrow(inputs) == 406, nrow(outputs) == 224,
          all(table(harvest$year, harvest$fleet) == 1), nrow(harvest) == 300,
          sum(harvest$value[harvest$year == 2019]) == 203,
          all(harvest$source_type[harvest$year < 2019] == "digitized"),
          abs(sum(harvest$value[harvest$year >= 2015])/5 - 240) < 2,
          nrow(index) == 99, !1958 %in% index$year, length(unique(index$survey)) == 4,
          abs(index$value[index$survey == "Queensland gillnet" & index$year == 1989] - 35) < .6,
          setequal(maturity$age, 0:6), maturity$value[maturity$age == 0] == 0,
          sum(maturity$value) == 6, setequal(ssb$year, 1945:2019),
          ssb$value[ssb$year == 2019] == .51, abs(ssb$value[ssb$year == 1945] - .79) <= .02,
          setequal(rd$year, 1954:2018), rd$value[rd$year == 2018] == -.349,
          rd$lwr[rd$year == 2018] == -.5745,
          outputs$value[outputs$measure == "natural_mortality"] == 1.31)

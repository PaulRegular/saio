id <- "qld_sand_whiting_seq_2019"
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
b <- subset(outputs, measure == "SSB")
e <- subset(outputs, measure == "exploitable_biomass")
r <- subset(outputs, measure == "recruitment")
stopifnot(assessment$terminal_year == 2017, assessment$model_family == "SAIGE",
          grepl("7041", assessment$assessment_url),
          nrow(h) == 73, all(h$source_type == "digitized"),
          abs(mean(h$value[h$year >= 2013]) - 272) < 5,
          nrow(index) == 80, all(index$unit == "kg/day"),
          setequal(index$region, c("Fraser","Moreton")),
          all(m$value[order(m$age)] == c(0,.2,.65,.95,1)),
          all(b$unit == "tonnes"), all(r$unit == "million fish"),
          nrow(e) == 73, setequal(r$year, 1945:2017), setequal(b$year, 1945:2017),
          max(abs(diff(e$value[order(e$year)]))) < 500,
          abs(b$value[b$year == 2017] - 1080) < 50,
          abs(r$value[r$year == 2017] - 27.4) < .5,
          outputs$value[outputs$measure == "natural_mortality_from_5"] == 0.2004)

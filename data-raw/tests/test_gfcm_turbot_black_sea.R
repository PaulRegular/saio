source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "gfcm_turbot_black_sea_2021"
run <- read("assessments", id, "assessment_id")
i <- read("inputs", id, "assessment_id")
o <- read("outputs", id, "assessment_id")
n <- subset(i, measure == "numbers_at_age" & type == "catch")
wgt <- subset(i, type == "catch_weight")
survey <- subset(i, type == "index")
stopifnot(run$terminal_year == 2020, grepl("TUR_GSA_29_2020", run$data_url),
          nrow(n) == 710, nrow(wgt) == 655, sum(wgt$age == 1) == 16,
          subset(n, year == 1950 & age == 1)$value == .01,
          subset(n, year == 2020 & age == 2)$value == 225,
          subset(wgt, year == 2020 & age == 3)$value == 2.04,
          all(subset(i, type == "M")$value == .19),
          subset(i, type == "maturity" & age == 3 & sex == "female")$value == .43167,
          nrow(survey) == 1470, length(unique(survey$survey)) == 8,
          subset(survey, survey == "Turkey East autumn" & age == 8 & year == 2019)$value == 8.12236e-7,
          subset(survey, survey == "Bulgaria autumn" & age == 11 & year == 2019)$value == .404513132,
          subset(survey, survey == "Bulgaria spring" & age == 1 & year == 2020)$value == 6.13)
# Reproduce the scale and the published discrepancies without correcting either series.
x <- merge(n, wgt, by = c("year","age"))
tonnes <- with(x, tapply(value.x * value.y, year, sum, na.rm = TRUE))
ratio <- tonnes/subset(i, measure == "catch_biomass")$value
stopifnot(abs(median(ratio) - 1) < .001, min(ratio) > .810, min(ratio) < .811,
          nrow(o) == 355, all(o$lwr <= o$value & o$value <= o$upr),
          subset(o, year == 2020 & measure == "recruitment")$value == 2219.019,
          subset(o, year == 2020 & measure == "SSB")$value == 6397.271,
          subset(o, year == 2020 & measure == "SSB")$upr == 9646.248,
          all(subset(o, measure == "Fbar")$age_group == "4-8"),
          subset(o, year == 2020 & measure == "Fbar")$value == .281875)

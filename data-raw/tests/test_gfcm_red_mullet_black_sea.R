source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "gfcm_red_mullet_black_sea_2021"
run <- read("assessments", id, "assessment_id")
i <- read("inputs", id, "assessment_id")
o <- read("outputs", id, "assessment_id")
n <- subset(i, type == "catch")
survey <- subset(i, type == "index" & survey == "Turkey East trawl")
stopifnot(run$terminal_year == 2020, grepl("MUT_GSA_29_2020",run$data_url),
          nrow(n) == 31*7, all(n$unit == "thousand fish"), nrow(survey) == 5*5,
          subset(n, year == 1990 & age == 0)$value == 9630,
          subset(n, year == 2020 & age == 1)$value == 80999,
          subset(i, type == "catch_weight" & year == 2020 & age == 6)$value == .1019,
          all(subset(i, type == "M")$value == c(1.74951,.938372,.748035,.673105,.63803,.620291,.610969)),
          all(subset(i, type == "maturity")$value == c(0,.6,.8,1,1,1,1)),
          subset(survey, year == 2016 & age == 0)$value == 6.313589,
          subset(survey, year == 2020 & age == 4)$value == .000868,
          subset(i, survey == "Turkey commercial CPUE" & year == 2009 & age == 1)$value == 625.4234)
# Independent checks against Figure 5.1.6-4 and the final advice text.
f <- subset(o, measure == "Fbar")
b <- subset(o, measure == "SSB")
r <- subset(o, measure == "recruitment")
stopifnot(nrow(o) == 93, all(o$source_type == "digitized"), all(is.na(o$lwr)),
          abs(mean(tail(f$value,3)) - .81) < .01, f$year[which.max(f$value)] == 2016,
          b$year[which.max(b$value)] == 1994, abs(b$value[1] - 8600) < 100,
          abs(b$value[31] - 4800) < 100, r$year[which.max(r$value)] == 2013,
          abs(r$value[31] - 3200000) < 100000)

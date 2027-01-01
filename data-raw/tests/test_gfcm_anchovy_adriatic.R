source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "gfcm_anchovy_adriatic_2021"
run <- read("assessments", id, "assessment_id")
i <- read("inputs", id, "assessment_id")
o <- read("outputs", id, "assessment_id")
n <- subset(i, type == "catch")
tuning <- subset(i, type == "index")
ls <- subset(tuning, survey == "MEDIAS Lsurvey")
east <- subset(tuning, survey == "MEDIAS EchoEast 17" & age == 2)
stopifnot(run$terminal_year == 2019, grepl("ANE_GSA_17-18_2019",run$data_url),
          nrow(n) == 60, all(n$unit == "thousand fish"), nrow(tuning) == 75,
          subset(n, year == 2003 & age == 0)$value == 184796,
          subset(n, year == 2019 & age == 2)$value == 312947,
          all(ls$age %in% 1:2), subset(ls, year == 2015 & age == 1)$value == 25234579,
          all(east$year[is.na(east$value)] == 2017:2018), east$value[east$year == 2019] == 1716,
          all(subset(i, type == "M")$value == c(2.75,1.21,.89,.76)),
          !any(i$type %in% c("weight","catch_weight")))
stopifnot(nrow(o) == 100L, all(o$lwr <= o$value & o$value <= o$upr),
          subset(o, year == 2006 & measure == "SSB")$value == 58720,
          subset(o, year == 2019 & measure == "SSB")$lwr == 12302,
          subset(o, year == 2019 & measure == "recruitment")$value == 79422479,
          all(subset(o, measure == "Fbar")$age_group == "1"),
          subset(o, year == 2019 & measure == "Fbar")$value == 1.2216)

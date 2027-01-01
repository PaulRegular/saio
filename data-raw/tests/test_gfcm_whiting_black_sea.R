source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "gfcm_whiting_black_sea_2021"
run <- read("assessments", id, "assessment_id")
i <- read("inputs", id, "assessment_id")
o <- read("outputs", id, "assessment_id")
n <- subset(i, measure == "numbers_at_age")
wgt <- subset(i, type == "catch_weight")
land <- subset(i, measure == "landings_biomass")
a <- read("assumptions",id,"assessment_id")
sop <- scan(text = a$notes[a$setting == "SOP"],sep = ",",quiet = TRUE)
stopifnot(run$terminal_year == 2020, grepl("WHG_GSA_29_2020",run$data_url),
          nrow(n) == 189, nrow(wgt) == 189, !any(i$type == "index"),
          subset(n, year == 1994 & age == 0)$value == 725937.012,
          subset(wgt, year == 1994 & age == 0)$value == .004278,
          subset(n, year == 2020 & age == 1)$value == 311273.391,
          subset(i, type == "M" & age == 1)$value == .2942217,
          subset(i, type == "maturity" & age == 2)$value == .765)
# The published SOP factors align the historical model catch with landings
# fourteen years earlier. Never alter Table 6 dates to hide this discrepancy.
x <- merge(n,wgt,by = c("year","age"))
calc <- with(x,tapply(value.x * value.y,year,sum)) / sop
reported <- subset(o, measure == "catch_biomass")
stopifnot(length(sop) == 27, max(abs(calc - land$value[1:27])) < 1,
          all(reported$year == land$year[1:27] + 14L),
          max(abs(reported$value - calc)) < 150,
          land$value[land$year == 2020] == 8719, tail(reported$value,1) == 7947.7,
          sum(o$source_type == "digitized") == 104L,
          all(subset(o, year == 2020)$source_type == "official_table"),
          subset(o, year == 2020 & measure == "SSB")$value == 9802,
          subset(o, year == 2020 & measure == "recruitment")$value == 1189652,
          subset(o, year == 2014 & measure == "Fbar")$value > 2.7,
          subset(o, year == 2002 & measure == "SSB")$value > 66000)

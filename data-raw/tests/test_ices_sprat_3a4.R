source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "ices_sprat_3a4_2026"
i <- read("inputs", id, "assessment_id")
o <- read("outputs", id, "assessment_id")
n <- subset(i, type == "catch")
survey <- subset(i, type == "index")
stopifnot(nrow(n) == 46 * 8, all(n$unit == "thousand fish"), all(n$year_basis == "model_year"),
          subset(n, year == 1980 & season == "S1" & age == 1)$value == 22119939,
          subset(n, year == 2025 & season == "S2" & age == 0)$value == 116,
          nrow(survey) == 318L, all(survey$basis == "index_scale"),
          all(subset(survey, survey == "IBTS_Q1")$season == "S2"),
          subset(survey, survey == "IBTS_Q1" & year == 1982 & age == 0)$value == 1723199.8,
          subset(survey, survey == "IBTS_Q3" & year == 2025 & age == 1)$value == 225089940,
          subset(survey, survey == "HERAS" & year == 2025 & age == 1)$value == 48781500,
          !any(survey$survey == "HERAS" & survey$age > 2),
          subset(i, type == "M" & year == 2025 & age == 1 & season == "S1")$value == .78)

# Check July biomass and seasonal mortality against independent annual tables.
first <- subset(o, measure == "numbers_at_age" & season == "S1")
bio <- subset(i, season == "S1" & type %in% c("catch_weight","maturity"))
x <- merge(first, subset(bio, type == "catch_weight"), by = c("year","age"))
x <- merge(x, subset(bio, type == "maturity")[c("year","age","value")], by = c("year","age"))
b <- with(x, tapply(value.x * value.y * value / 1000, year, sum))
ssb <- subset(o, measure == "SSB")
f <- subset(o, measure == "fishing_mortality_at_age")
annual <- subset(f, unit == "yr-1")
seasonal <- aggregate(value ~ year + age, subset(f, unit == "season-1"), sum)
pair <- merge(annual, seasonal, by = c("year","age"))
stopifnot(nrow(x) == 46 * 3, nrow(ssb) == 46L, max(abs(b/ssb$value - 1)) < .0006,
          all(subset(first, age == 0)$value == subset(o, measure == "recruitment")$value),
          nrow(pair) == 46 * 4, max(abs(pair$value.x - pair$value.y)) < .0011,
          ssb$value[ssb$year == 2025] == 199809, ssb$lwr[ssb$year == 2025] == 154418,
          ssb$upr[ssb$year == 2025] == 258543, all(grepl("90%", ssb$notes)))

# Check independent cells in the 66th SAW report. A transpose preserves
# dimensions and grand totals, so also check ages within each year.
source("data-raw/scripts/shared/read_curation_database.R")
id <- "nefsc_summer_flounder_2018"
x <- read_assessment(id, read_database("database", assessment_id = id))
i <- x$inputs
o <- x$outputs
catch <- subset(i, type == "catch" & measure == "numbers_at_age")
spring <- subset(i, type == "index" & survey == "NEFSC Bigelow spring trawl")
fall <- subset(i, type == "index" & survey == "NEFSC Bigelow fall trawl")
n <- subset(o, measure == "numbers_at_age")
recruits <- subset(o, measure == "recruitment")
totals <- subset(o, measure == "total_numbers")
f <- subset(o, measure == "fishing_mortality_at_age")
age0 <- subset(n, age == 0)
annual <- tapply(n$value, n$year, sum)
first <- subset(catch, fleet == "Published total" & year == 1982)
stopifnot(
  nrow(i) == 1872L, nrow(o) == 684L,
  identical(as.numeric(first$value[order(first$age)]), c(5708, 22559, 9352, 1349, 473, 126, 85, 86)),
  catch$value[catch$fleet == "Commercial landings" & catch$year == 1983 & catch$age == 2] == 6562,
  catch$value[catch$fleet == "Recreational landings" & catch$year == 1983 & catch$age == 2] == 6198,
  sum(spring$age == 0) == 9L, all(spring$value[spring$age == 0] == 0),
  spring$value[spring$year == 2012 & spring$age == 3] == 2.60,
  fall$value[fall$year == 2012 & fall$age == 3] == 1.96,
  i$value[i$type == "maturity" & i$year == 2010 & i$age == 1] == 0.77,
  f$value[f$year == 2016 & f$age == 4] == 0.417,
  n$value[n$year == 1982 & n$age == 1] == 56043,
  nrow(age0) == 36L, nrow(recruits) == 36L, nrow(totals) == 36L,
  all(age0$value == recruits$value[match(age0$year, recruits$year)]),
  all(totals$value == annual[as.character(totals$year)])
)
cat("Summer flounder 2018 year and age alignment passed.\n")

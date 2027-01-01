source("data-raw/scripts/shared/dfo_pacific_herring.R")
reports <- herring_reports()
areas <- c("HG", "PRD", "CC", "WCVI")
for (i in seq_along(areas)) {
  code <- areas[i]
  x <- pacific_herring(code, reports)
  stopifnot(nrow(x$stocks) == 1L, x$stocks$authority_stock_id == code,
            identical(x$assessments$is_current, c(TRUE, FALSE)),
            !anyNA(x$inputs$value), !anyNA(x$outputs$value),
            all(is.na(x$inputs$age[x$inputs$type == "index"])))
  ids <- x$assessments$assessment_id
  old <- subset(x$inputs, assessment_id == ids[2])
  current <- subset(x$inputs, assessment_id == ids[1])
  sample <- subset(old, measure == "frequency_at_age")
  weights <- subset(old, type == "weight")
  stopifnot(nrow(sample) == 9 * c(72, 119, 93, 90)[i],
            all(sample$basis == "native_frequency"), min(sample$age) == 2,
            max(sample$age) == 10, sum(sample$value[sample$year == 1951]) == c(1476, 4682, 5316, 4037)[i],
            nrow(weights) == 67 * 9, all(weights$unit == "kg/fish"),
            nrow(subset(old, type == "index" & survey == "Surface spawn survey")) == 37,
            nrow(subset(old, type == "index" & survey == "Dive spawn survey")) == 30)
  ssb <- subset(x$outputs, measure == "SSB" & year == 2017)
  stopifnot(ssb$value[ssb$scenario == "AM1"] == c(7.336, 22.821, 49.624, 32.805)[i],
            ssb$value[ssb$scenario == "AM2"] == c(3.963, 21.738, 30.474, 17.742)[i])
  y <- subset(x$outputs, assessment_id == ids[1] & scenario == "")
  if (code == "PRD") {
    # The 2017 landed tonnes in Table 2 agree with all three gear totals in B.2.
    tonnes <- sum(old$value[old$measure == "landings_biomass" & old$year == 2017]) * 1000
    stopifnot(abs(tonnes - 2849) < 1e-6, x$assessments$terminal_year[1] == 2024,
              max(current$year, na.rm = TRUE) == 2024, min(current$age, na.rm = TRUE) == 1,
              y$value[y$measure == "SSB"] == 45.2, y$value[y$measure == "relative_spawning_biomass"] == .91)
  } else {
    now <- subset(current, type == "index")
    before <- subset(old, type == "index" & year >= 2016)
    stopifnot(all(now$unit == "tonnes"), nrow(now) == 10,
              now$value[10] == c(8947, NA, 32504, 47525)[i])
    # Later editions can revise spawn totals. Never overwrite the original observations.
    stopifnot(abs(now$value[1] - before$value[1] * 1000) < 1e-6,
              abs(now$value[2] - before$value[2] * 1000 - if (i == 4) 742 else 0) < 1e-6)
    a <- subset(current, type == "weight")
    stopifnot(identical(a$year, 1951:2025), all(a$source_type == "digitized"), all(a$age == 3),
              max(abs(a$value[1:67] - weights$value[weights$age == 3])) < .0021,
              a$value[75] == c(.079, NA, .072, .081)[i])
    end <- subset(y, year == 2025)
    stopifnot(end$value[end$measure == "SSB"] == c(7.219, NA, 25.025, 62.16)[i],
              end$value[end$measure == "recruitment"] == c(301.251, NA, 416.677, 463.64)[i],
              all(end$lwr < end$value & end$value < end$upr))
  }
}

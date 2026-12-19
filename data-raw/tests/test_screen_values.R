# Rscript data-raw/tests/test_screen_values.R
source("data-raw/scripts/shared/screen_values.R")

empty <- data.frame()
no_flags <- screen_values(empty, empty)
stopifnot(identical(names(no_flags), c("assessment_id", "check", "detail", "n")),
  !nrow(no_flags))

# Two sexes share one denominator. An intentional zero cell remains a cell.
p <- data.frame(assessment_id = "example", type = "catch", measure = "proportion_at_age",
  fleet = "A", sex = rep(c("male", "female"), each = 3), year = 2010L, age = 1:3,
  value = c(0, 0.2, 0.1, 0.25, 0.15, 0.3), unit = "proportion")
x <- data.table::as.data.table(p)
original <- data.table::copy(x)
stopifnot(!nrow(screen_values(x, empty)), identical(x, original))
flags <- screen_values(rbind(p, transform(p, year = 2011L),
  transform(p, year = 2012L, value = value / 2),
  transform(p, year = 2013L, value = replace(value, 2, NA_real_))), empty)
stopifnot(setequal(flags$check, c("review_repeated_composition", "review_composition_sum")),
  all(flags$n == 1L))
# Degenerate distributions and incomplete observations do not imply copies.
point <- transform(p, value = c(1, 0, 0, 0, 0, 0))
stopifnot(!nrow(screen_values(rbind(point, transform(point, year = 2011L)), empty)))

w <- transform(p, type = "weight", measure = "weight_at_age",
  unit = "g per fish", basis = "kg_per_fish")
o <- data.frame(assessment_id = "example", measure = "SSB", value = c(1, 2, 3),
  lwr = c(2, 4, NA), upr = c(0, 5, NA), se = c(-1, 0, NA))
flags <- screen_values(w, o)
stopifnot(setequal(flags$check, c("weight_basis", "negative_se", "reversed_interval",
  "review_outside_interval")), flags$n[flags$check == "weight_basis"] == 6L)

pop <- data.frame(assessment_id = "example", type = "population", measure = "numbers_at_age",
  year = rep(2010:2012, each = 4), age = 1:4, value = 4:1, unit = "fish")
total <- transform(pop[1, ], measure = "total_numbers", age = NA_integer_, value = 10)
rec <- transform(pop[1, ], type = "recruitment", measure = "recruitment")
stopifnot(!nrow(screen_values(empty, rbind(pop, total, rec))))
# A separate unit or restricted age group cannot be compared with all-age N.
other <- transform(total, unit = "thousand fish", value = 0.01)
stopifnot(!nrow(screen_values(empty, rbind(pop, other))))
grouped <- transform(rbind(pop, total), age_group = c(rep("", nrow(pop)), "3+"))
grouped$value[nrow(grouped)] <- 3
stopifnot(!nrow(screen_values(empty, grouped)))
stopifnot(!nrow(screen_values(empty, rbind(pop, transform(rec, age = 2L, value = 6)))))
flags <- screen_values(empty, rbind(pop[-7, ], transform(total, value = 15),
  transform(rec, value = 9)))
stopifnot(setequal(flags$check, c("review_age_grid", "review_age_total",
  "review_recruitment")), all(flags$n == 1L))
paired <- transform(p, observation_id = paste0("annual_", sex))
stopifnot(!nrow(screen_values(paired, empty)))
rounded <- transform(p, value = replace(value, 1, 0.01))
stopifnot(!nrow(screen_values(rounded, empty)))
pop$value <- seq_len(nrow(pop))
catch <- transform(pop, type = "catch")
flags <- screen_values(catch[nrow(catch):1, ], pop)
stopifnot(identical(flags$check, "review_population_matches_catch"), flags$n == 12L)
catch$value[1] <- 0
stopifnot(!nrow(screen_values(catch, pop)))
cat("Numerical screening checks passed.\n")

source("data-raw/scripts/shared/read_curation_database.R")

id <- "gsmfc_gulf_menhaden_2024"
db <- read_database("database", stock_id = "gsmfc_gulf_menhaden")
run <- read_assessment(id, db)
a <- run$assessment
i <- run$inputs
o <- run$outputs
select <- function(x, measure) {
  z <- x[x$measure == measure, ]
  z[order(z$year, z$age, as.numeric(z$length_bin)), , drop = FALSE]
}
annual <- function(x, measure) {
  z <- x[x$measure == measure, ]
  z[order(z$year, z$age), , drop = FALSE]
}
stopifnot(nrow(a) == 1L, a$assessment_year == 2024, a$terminal_year == 2023,
          a$estimate_terminal_year == 2023, a$framework_year == 2018,
          grepl("sedar-97-gsmfc", a$assessment_url), a$is_current, a$is_applied,
          all(c(a$assumptions_status, a$inputs_status, a$outputs_status) == "partial"),
          nrow(i) == 907L, nrow(o) == 905L, nrow(run$assumptions) == 25L)

# Tables 1-5 and the fixed schedules in SEDAR 63 Appendix A2.
years <- 1977:2023
m <- select(i, "natural_mortality_at_age")
w <- select(i, "spawning_weight_at_age")
cw <- select(i, "catch_weight_at_age")
p <- select(i, "proportion_female_at_age")
mat <- select(i, "maturity_at_age")
fec <- select(i, "fecundity_at_age")
catch <- select(i, "landings_biomass")
comp <- select(i, "proportion_at_age")
lengths <- select(i, "proportion_at_length")
j <- select(i, "recruitment_index")
g <- select(i, "relative_abundance_index")
jcv <- select(i, "recruitment_index_cv")
gcv <- select(i, "abundance_index_cv")
stopifnot(
  identical(m$value, c(1.67, 1.26, 1.10, 1.02, 0.98)), all(is.na(m$year)),
  identical(w$value, c(0, 53.4, 97.5, 146.7, 196.4)),
  identical(cw$value, c(35.9, 89.3, 140.4, 179.9, 207.6)),
  all(w$unit == "g per fish"), all(cw$unit == "g per fish"), all(p$value == 0.5),
  all(mat$value == c(0, 0.8, 1, 1, 1)), all(mat$sex == "female"),
  all(fec$value == c(0, 164106, 404404, 744264, 1149697)),
  all(catch$year == years), all(catch$unit == "1000 metric tons"),
  catch$value[1] == 447.73, catch$value[24] == 591.05, catch$value[47] == 436.53,
  all(select(i, "catch_cv")$value == 0.04), all(catch$fleet != comp$fleet[1]),
  !any(i$type == "catch" & i$measure == "numbers_at_age"),
  all(g$year == 1988:2023), all(j$year == 1996:2023),
  all(g$sampling_time == 0.5), all(j$sampling_time == 0.25),
  all(gcv$year == g$year), all(jcv$year == j$year), all(is.na(g$age)),
  all(g$value[c(1,36)] == c(0.87,1.95)), all(j$value[c(1,28)] == c(1.28,0.27)),
  all(gcv$value[c(1,36)] == 0.08), all(jcv$value[c(1,28)] == c(0.26,0.20)),
  all(comp$year == rep(years, each = 5)), all(comp$age == rep(0:4, 47)),
  all(comp$value[comp$year == 2023] == c(.001, .209, .490, .243, .057)),
  all(abs(tapply(comp$value, comp$year, sum) - 1) <= .00101),
  all(lengths$year == rep(1996:2023, each = 15)),
  all(lengths$length_bin == rep(seq(85, 225, 10), 28)),
  lengths$value[lengths$year == 2023 & lengths$length_bin == 135] == .23,
  all(is.na(lengths$sample_size)), all(is.na(comp$sample_size)),
  isTRUE(all.equal(range(tapply(lengths$value, lengths$year, sum)), c(.97, 1.01)))
)

# Independent checks across Tables 6-10, allowing for rounded N and F.
at_age <- function(measure, ages) {
  z <- annual(o, measure)
  stopifnot(all(z$year == rep(years, each = length(ages))),
            all(z$age == rep(ages, length(years))))
  matrix(z$value, byrow = TRUE, ncol = length(ages))
}
N <- at_age("numbers_at_age", 0:4)
B <- at_age("biomass_at_age", 1:4)
F_age <- at_age("fishing_mortality_at_age", 0:4)
F_full <- annual(o, "fishing_mortality_summary")
eggs <- annual(o, "total_egg_production")
repro <- p$value * mat$value * fec$value
relative <- F_age[, 2] / F_full$value
stopifnot(
  all(N[47, ] == c(47.02, 46.74, 7.56, 1.77, .33)),
  all(B[47, ] == c(2495.94, 736.62, 259.76, 64.59)),
  all(F_age[47, ] == c(0, .06, .40, .35, .35)), all(F_age[, 3] == F_full$value),
  all(abs(F_age[, 4] - .87 * F_full$value) < .0094), all(F_age[, 4] == F_age[, 5]),
  all(relative[years <= 1995] > .28), all(relative[years >= 1996] < .16),
  all(annual(o, "recruitment")$value == N[, 1]),
  all(abs(B - sweep(N[, -1], 2, w$value[-1], "*")) <=
      matrix(rep(.005 * (w$value[-1] + 1), each = 47), ncol = 4)),
  all(abs(eggs$value - N %*% repro) < .005 * sum(repro) + .5),
  eggs$value[1] == 2451661, eggs$value[47] == 5443761,
  all(eggs$unit == "billion eggs"), !any(o$measure == "SSB"),
  all(abs(annual(o[!is.na(o$year), ], "egg_production_ratio_to_threshold")$value -
          eggs$value / 1315586) <= .005),
  annual(o, "mean_egg_production")$value == 4525923,
  all(is.na(o$year[!is.na(o$scenario)])), all(is.na(o$se)),
  !any(o$year > 2023, na.rm = TRUE))

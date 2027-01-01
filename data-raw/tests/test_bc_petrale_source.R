source("data-raw/scripts/shared/read_curation_database.R")
source("data-raw/scripts/dfo_petrale_bc/bc_petrale_posterior.R")
id <- "dfo_petrale_bc_2024"
x <- read_assessment(id, read_database("database", assessment_id = id))
stopifnot(x$stocks$scientific_name == "Eopsetta jordani", is.na(x$stocks$charbonneau_id),
  x$stocks$ocean == "Northeast Pacific", x$assessment$assessment_year == 2024,
  x$assessment$terminal_year == 2023, x$assessment$estimate_terminal_year == 2024,
  x$assessment$is_current, x$assessment$is_applied,
  all(x$assessment[c("inputs_status", "outputs_status", "assumptions_status")] == "partial"))

stopifnot(x$assessment$data_url == "https://doi.org/10.5281/zenodo.17236771")
i <- subset(x$inputs, type == "M")
stopifnot(nrow(i) == 3L, all(i$type == "M"), all(i$basis == "per_year"),
  setequal(i$measure, c("fixed_mortality_medium", "fixed_mortality_low", "fixed_mortality_high")),
  identical(i$value[match(c("fixed_mortality_low", "fixed_mortality_medium", "fixed_mortality_high"), i$measure)], c(.124, .154, .184)),
  all(is.na(i$age)), all(is.na(i$year)), all(is.na(i$sex)), all(is.na(i$sampling_time)),
  !any(i$type %in% c("catch", "index", "weight", "maturity")))
catch <- subset(x$inputs, type == "catch" & measure == "total_biomass")
index <- subset(x$inputs, type == "index" & measure == "total_biomass")
ages <- subset(x$inputs, measure == "proportion_at_age")
errors <- subset(x$inputs, measure == "ageing_error_sd")
n <- split(ages, ages$observation_id)
stopifnot(
  identical(as.integer(catch$year), 1938:2023), all(catch$value > 0),
  all(catch$unit == "t"), round(mean(tail(catch$value, 5))) == 630,
  tail(catch$value, 1) == 769.314,
  sum(x$inputs$measure == "catch_se") == 86L,
  sum(x$inputs$measure == "log_index_sd") == 32L,
  nrow(index) == 32L, all(index$value > 0),
  all(abs(index$sampling_time - ifelse(index$survey == "QCS_SYNOPTIC", .5, 5/12)) < 1e-10),
  nrow(ages) == 1364L, length(n) == 31L, all(ages$value >= 0),
  all(vapply(n, function(z) {
    nrow(z) == 44L && abs(sum(z$value) - 1) < 2e-6 &&
      all(table(z$sex) == 22L) && length(unique(z$sample_size)) == 1L &&
      all(z$sample_size > 0) && all(z$age_error == 1 & z$partition == 0)
  }, logical(1L))),
  setequal(ages$year[ages$type == "catch"], c(2004, 2006, 2008, 2010:2013)),
  all(abs(ages$sampling_time[ages$type == "index"] - 5/12) < 1e-10),
  identical(as.integer(errors$age), 0:22),
  errors$value[1] == .142, tail(errors$value, 1) == 2.38
)

# Verify the original cells against the archived document when it is cached.
path <- "source_cache/dfo_petrale_bc/dfo_petrale_bc_2024/Petrale_Supplement.docx"
if (file.exists(path)) {
  source("data-raw/scripts/dfo_petrale_bc/recover_bc_petrale_2024.R")
  rebuilt <- recover_bc_petrale_2024(x, path)$inputs
  fields <- c("type", "measure", "fleet", "survey", "sex", "year", "age")
  key <- function(z) do.call(paste, z[fields])
  stopifnot(!anyDuplicated(key(rebuilt)), setequal(key(rebuilt), key(x$inputs)))
  at <- match(key(rebuilt), key(x$inputs))
  for (field in c("value", "sample_size", "sampling_time")) {
    stopifnot(isTRUE(all.equal(rebuilt[[field]], x$inputs[[field]][at])))
  }
}
o <- subset(x$outputs, is.na(scenario) | !nzchar(scenario))
ssb <- o[o$measure == "SSB", ]
terminal <- ssb[ssb$year == 2024, ]
published <- o[o$measure == "published_terminal_SSB", ]
stopifnot(nrow(ssb) == 87L, identical(ssb$year, 1938:2024),
  all(ssb$unit == "t"), all(ssb$sex == "female"), all(ssb$region == "BC coast"),
  all(ssb$source_type == "derived_source_output"), all(is.na(o$se)), all(is.na(o$age)),
  all(ssb$lwr > 0 & ssb$lwr <= ssb$value & ssb$value <= ssb$upr),
  all(grepl("95% credible", ssb$notes, fixed = TRUE)),
  abs(terminal$value - 17274.8) < 1e-8,
  abs(terminal$lwr - 10512.465) < 1e-7, abs(terminal$upr - 28107.5375) < 1e-7,
  published$value == 17330, published$lwr == 10830, published$upr == 27977,
  terminal$value != published$value, published$source_type == "official_table",
  !any(o$measure %in% c("numbers_at_age", "fishing_mortality_at_age", "recruitment", "natural_mortality_at_age")))
a <- x$assumptions
stopifnot(setequal(a$survey[!is.na(a$survey)], c("QCS_SYNOPTIC", "HS_SYNOPTIC", "WCVI_SYNOPTIC")),
  all(is.finite(as.numeric(a$value[a$setting == "sampling_time"]))),
  a$value[a$setting == "age_range"] == "0-22",
  a$value[a$setting == "plus_group"] == "22",
  a$value[a$setting == "recruitment_age"] == "0",
  a$value[a$setting == "modeled_years"] == "1938-2023")

# Medians and equal-tail intervals are calculated per year, without averaging
# component intervals or replacing subset summaries with published values.
draws <- expand.grid(iter = 1:4, year = 2000:2001)
draws$b <- rep(c(1, 2, 3, 10), 2) * rep(c(1, 2), each = 4)
draws$bmsy <- rep(1:4, 2)
s <- summarize_bc_petrale_posterior(draws, 2000:2001)
stopifnot(identical(s$value, c(2.5, 5)),
  isTRUE(all.equal(s$lwr, c(1.075, 2.15))),
  isTRUE(all.equal(s$upr, c(9.475, 18.95))),
  identical(s, summarize_bc_petrale_posterior(draws[8:1, ], 2000:2001)))
testthat::expect_error(summarize_bc_petrale_posterior(draws[-1, ], 2000:2001), "complete year grid")
testthat::expect_error(summarize_bc_petrale_posterior(rbind(draws, draws[1, ]), 2000:2001), "complete year grid")
bad <- draws; bad$b[1] <- NA_real_
testthat::expect_error(summarize_bc_petrale_posterior(bad, 2000:2001), "positive[[:space:]]+biomass")
bad <- draws; bad$b[1] <- -1
testthat::expect_error(summarize_bc_petrale_posterior(bad, 2000:2001), "positive[[:space:]]+biomass")
bad <- draws; bad$bmsy[1] <- 10
testthat::expect_error(summarize_bc_petrale_posterior(bad, 2000:2001), "constant across years")
testthat::expect_error(summarize_bc_petrale_posterior(draws[, -1], 2000:2001), "require iter")
cat("BC petrale source provenance, subset/published uncertainty, component M scalars and base-M inputs passed.\n")

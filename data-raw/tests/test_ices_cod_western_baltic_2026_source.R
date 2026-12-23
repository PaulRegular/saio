source("data-raw/scripts/shared/read_curation_database.R")

database <- read_database("database", stock_id = "ck_ices_wgbfas_morhua_bs")
source_data <- read_assessment("ices_cod_western_baltic_2026", database)
old <- read_assessment("ices_cod_western_baltic_2025", database)
inputs <- source_data$inputs
outputs <- source_data$outputs
rows <- function(x, type, measure) x[x$type == type & x$measure == measure,,drop=FALSE]
catch <- rows(inputs,"catch","numbers_at_age")
q1 <- inputs[!is.na(inputs$survey) & inputs$survey == "BITS Q1",,drop=FALSE]
q4 <- inputs[!is.na(inputs$survey) & inputs$survey == "BITS Q4",,drop=FALSE]
fej <- inputs[!is.na(inputs$survey) & inputs$survey == "FEJUCS",,drop=FALSE]
n <- rows(outputs,"population","numbers_at_age")
ssb <- rows(outputs,"biomass","SSB")
r <- rows(outputs,"recruitment","recruitment")
f <- rows(outputs, "mortality", "fishing_mortality_at_age")
shared <- is.na(f$age)
f_first <- f[f$year == 1985 & !shared & f$age == 1, ]
fbar <- rows(outputs, "mortality", "Fbar")
harvest <- rows(outputs,"mortality","harvest_rate")
m <- rows(inputs,"M","natural_mortality_at_age")

stopifnot(
  source_data$assessment$assessment_year == 2026L,
  source_data$assessment$terminal_year == 2025L,
  source_data$assessment$estimate_terminal_year == 2026L,
  isTRUE(source_data$assessment$is_current),
  identical(old$assessment$is_current,FALSE),
  source_data$assessment$inputs_status == "partial",
  source_data$assessment$outputs_status == "partial",
  nrow(catch) == 287L,
  identical(sort(unique(catch$year)),1985:2025),
  setequal(catch$age, 1:7),
  nrow(q1) == 124L, identical(sort(unique(q1$year)),1996:2026),
  all(grepl("2001 start",q1$notes)),
  all(grepl("pooled 4\\+ group",q1$notes)),
  nrow(q4) == 135L, identical(sort(unique(q4$year)),1999:2025),
  all(grepl("2001 start",q4$notes)),
  all(grepl("pooled 4\\+ group",q4$notes)),
  nrow(fej) == 15L, identical(fej$year[is.na(fej$value)], 2012L),
  nrow(m) == 8L, is.na(m$year),
  nrow(rows(inputs,"weight","weight_at_age")) == 336L,
  nrow(rows(inputs,"maturity","maturity_at_age")) == 8L,
  nrow(n) == 335L, !any(n$year == 2026 & n$age == 0),
  nrow(ssb) == 42L, nrow(r) == 42L,
  nrow(f) == 210L, all(f$source_type == "native_model"),
  all(grepl("WBCod2026/run/model.RData", f$source_reference, fixed = TRUE)),
  all(f$unit == "per year"), all(f$value > 0), all(f$se > 0),
  identical(sort(unique(f$year)), 1985:2026), all(table(f$year) == 5L),
  setequal(f$age[!shared], 1:4), all(f$age_group[shared] == "5-7+"),
  identical(sort(f$year[shared]), 1985:2026),
  nrow(f_first) == 1L, abs(f_first$value - 0.09540490949) < 1e-10,
  abs(f_first$se - 0.02069084139) < 1e-10,
  abs(f$value[shared & f$year == 2026] - 1.25872682) < 1e-8,
  max(abs(log(f$upr/f$value) - qnorm(.975)*f$se/f$value)) < 1e-10,
  max(abs(log(f$value/f$lwr) - qnorm(.975)*f$se/f$value)) < 1e-10,
  !any(outputs$measure %in% c("total_mortality_at_age", "total_mortality")),
  nrow(fbar) == 42L, all(fbar$age_group == "3-5"), all(fbar$unit == "per year"),
  nrow(harvest) == 41L, all(harvest$unit == "ratio"),
  all(is.na(c(ssb$se,r$se,n$se,fbar$se,harvest$se))),
  abs(ssb$value[ssb$year == 2026] - 2287) < 1e-10,
  abs(r$value[r$year == 2026] - 1678) < 1e-10,
  abs(harvest$value[harvest$year == 2025] - 0.028) < 1e-12,
  !anyDuplicated(paste(inputs$type,inputs$measure,inputs$survey,inputs$fleet,inputs$year,inputs$age)),
  !anyDuplicated(paste(outputs$type,outputs$measure,outputs$year,outputs$age))
)

# Match the original SAM object independently of the report parser.
model <- new.env()
load("source_cache/ck_ices_wgbfas_morhua_bs/ices_cod_western_baltic_2026/WBCod2026.RData",
     envir = model)
fit <- model$fit
d <- fit$data
observed <- rbind(catch, q4, q1, fej)
fleet <- rep(1:4, c(nrow(catch), nrow(q4), nrow(q1), nrow(fej)))
idx <- match(paste(observed$year, fleet, observed$age),
             paste(d$aux[, "year"], d$aux[, "fleet"], d$aux[, "age"]))
expected <- exp(d$logobs[idx])
cw <- rows(inputs, "catch", "observation_likelihood_weight")
observed_catch <- idx[fleet == 1 & !is.na(expected)]
ci <- match(paste(cw$year, cw$age), paste(d$aux[observed_catch, "year"], d$aux[observed_catch, "age"]))
stopifnot(
  all(inputs$source_type == "native_model"),
  setequal(idx, seq_along(d$logobs)), !anyDuplicated(idx),
  identical(is.na(observed$value), is.na(expected)), sum(is.na(expected)) == 6L,
  max(abs(observed$value - expected), na.rm = TRUE) < 1e-8,
  all(observed$sampling_time[fleet > 1] == d$sampleTimes[fleet[fleet > 1]]),
  all(catch$unit == "thousand fish"), all(observed$unit[fleet > 1] == "native survey-index units"),
  nrow(cw) == 283L, all(cw$value == d$weight[observed_catch[ci]]),
  all(cw$value == ifelse(cw$year >= 2020, 0.1, 1)),
  all(cw$basis == "relative_scale"), all(cw$unit == "relative scale")
)

# Check the labelled age columns, including report blanks and the shared row.
surface <- function(type, measure, native, ages) {
  z <- rows(inputs, type, measure)
  a <- drop(native)[, as.character(ages), drop = FALSE]
  k <- cbind(match(z$year, rownames(a)), match(z$age, colnames(a)))
  stopifnot(nrow(z) == length(a), !anyDuplicated(z[c("year", "age")]),
            all(z$value == a[k]), all(z$unit == "kg per fish"))
  z
}
dis <- surface("catch_weight", "discard_weight_at_age", d$disMeanWeight, 1:5)
land <- surface("catch_weight", "landings_weight_at_age", d$landMeanWeight, 1:7)
combined <- surface("catch_weight", "weight_at_age", d$catchMeanWeight, 1:7)
stock <- surface("weight", "weight_at_age", d$stockMeanWeight, 0:7)
mat <- rows(inputs, "maturity", "maturity_at_age")
terminal <- subset(land, year == 2025)
avg <- subset(dis, year == 2024 & age %in% 4:5)
stopifnot(
  all(terminal$value[order(terminal$age)] == c(0, 1.083, 2.265, 3.245, 4.415, 5.503, 5.596)),
  grepl("Blank", terminal$notes[terminal$age == 1]),
  all(avg$value[order(avg$age)] == c(1.358, .994)), all(grepl("Three-year", avg$notes)),
  sum(dis$year <= 2014) == 150L, sum(grepl("differs from SAM", stock$notes)) == 7L,
  stock$value[stock$year == 2023 & stock$age == 7] == 5.352,
  all(d$propMat == rep(mat$value[order(mat$age)], each = 42)),
  all(d$natMor == rep(m$value[order(m$age)], each = 42))
)

# Verify the printed summary and intervals against mean F, independent of the caption.
age_f <- stockassessment::faytable(fit)
native_mean <- stockassessment::fbartable(fit)
k <- cbind(match(f$year, rownames(age_f)), match(ifelse(shared, 5, f$age), colnames(age_f)))
reported <- fbar[match(rownames(native_mean), fbar$year), c("value", "lwr", "upr")]
stopifnot(max(abs(f$value - age_f[k])) < 1e-12,
          max(abs(as.matrix(reported) - native_mean)) <= .0005,
          max(abs(reported$value - rowMeans(age_f[, c("3", "4", "5")]))) <= .0005)

cat("Western Baltic cod 2026 report tables, coverage, missing cells, status, units, and uniqueness passed.\n")

# Run from the SAIO root after importing the original m25 data.
source("data-raw/scripts/shared/read_curation_database.R", local = TRUE)
aid <- "natmirc_hake_namibia_2025"
d <- read_database("database", assessment_id = aid)
x <- d$inputs
y <- d$outputs
stopifnot(d$stocks$stock_id == "natmirc_hake_namibia", d$stocks$ocean == "Southeast Atlantic",
          grepl("9e5fdfc86165d6fb1e526ae567b269dc93c5d753", d$assessments$model_url, fixed = TRUE),
          d$assessments$is_current, !d$assessments$is_applied,
          nrow(x) == 2234L, nrow(y) == 377L,
          all(y$source_type == "native_model"), all(x$sample_size[!is.na(x$sample_size)] == 50))

# Zero placeholders are absent. Preserve native non-unit frequency sums and within-year zeros.
fish <- subset(x, type == "catch" & !is.na(age))
survey <- subset(x, type == "index" & !is.na(age))
stopifnot(identical(sort(unique(fish$year)), c(1968:1988, 1997:2024)),
          all(fish$measure[fish$year <= 1988] == "frequency_at_age"),
          abs(sum(fish$value[fish$year == 1968]) - 1323.97) < 1e-6,
          fish$value[fish$year == 1968 & fish$age == 0] == 0,
          sum(fish$value[fish$year == 2024]) > 1.001,
          identical(sort(unique(survey$year[survey$survey == "Survey 1"])), 1990:2025),
          identical(sort(unique(survey$year[survey$survey == "Survey 2"])), c(1990L, 1992:1996)),
          all(table(c(fish$observation_id, survey$observation_id)) == 9L),
          all(survey$sampling_time == ifelse(survey$survey == "Survey 1", 0, 0.5)),
          sum(x$measure == "biomass_index_cv") == 42L,
          sum(x$measure == "relative_biomass_index") == 101L,
          sum(x$measure == "recruitment_index") == 17L)
catch <- subset(x, measure == "catch_biomass")
idx <- subset(x, survey == "Survey 1" & measure == "total_biomass")
stopifnot(all(catch$unit == "thousand_t"), catch$value[catch$year == 2025] == 140.001,
          idx$value[idx$year == 2025] == 865, all(idx$unit == "thousand_t"),
          idx$value[idx$year == 1990] == 586.771,
          any(grepl("Zero likelihood weight", x$notes), na.rm = TRUE))

# Check the units independently using the first-year equilibrium plus group.
ssb <- subset(y, measure == "SSB")
rec <- subset(y, measure == "recruitment")
m <- subset(x, type == "M")
maturity <- subset(x, type == "maturity")
w <- subset(x, measure == "start_weight_at_age" & year == 1964)
mid <- subset(x, measure == "catch_weight_at_age" & year == 1964)
stopifnot(all(w$unit == "g_per_fish"), all(mid$unit == "g_per_fish"),
          mid$value[mid$age == 8] == 2152, w$value[w$age == 8] == 1911,
          all(m$source_type == "reconstructed_source_input"),
          abs(m$value[m$age == 3] - 0.5) < 2e-6, m$value[1] == 2 * m$value[2],
          all(maturity$value == c(0.08, 0.26, 0.6, 0.86, 0.96, 0.99, 1, 1, 1)))
n <- rec$value[rec$year == 1964] * exp(-c(0, cumsum(m$value[1:8])))
n[9] <- n[9] / (1 - exp(-m$value[9]))
stopifnot(abs(sum((n * maturity$value * w$value)[2:9]) - ssb$value[ssb$year == 1964]) < 0.02,
          all(rec$unit == "billion_fish"), all(rec$age == 0),
          identical(sort(ssb$year), 1964:2025), identical(sort(rec$year), 1964:2025),
          ssb$value[ssb$year == 2025] == 490.867, ssb$lwr[ssb$year == 2025] == 397.231,
          ssb$upr[ssb$year == 2025] == 606.574, rec$value[rec$year == 2025] == 12.6874,
          all(abs(log(rec$lwr * rec$upr / rec$value^2)) < 2e-5),
          all(is.na(y$lwr[y$measure == "SSB_ratio_to_unfished"])),
          subset(y, measure == "SSB_ratio_to_SSBMSY" & year == 2025)$value == 0.521226)
cat("Checked the original Namibian hake m25 data and output definitions.\n")

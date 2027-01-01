source("data-raw/scripts/adfg_sablefish_nsei/001_import_2026.R")
z <- nsei_2026()
i <- z$inputs
o <- z$outputs
mr <- subset(i, measure == "total_numbers" & survey == "Mark-recapture")
d <- read.csv("source_cache/adfg_sablefish_nsei/adfg_sablefish_nsei_2026/data/tmb_inputs/abd_indices_2025.csv")
stopifnot(min(mr$year) == 2005, all(mr$unit == "million fish"),
          max(abs(mr$value - d$mr[match(mr$year, d$year)])) < 1e-10,
          abs(mr$value[mr$year == 2020] - 3.069243) < 1e-6,
          abs(mr$value[mr$year == 2022] - 3.925208) < 1e-6)
ages <- subset(i, measure == "proportion_at_age")
stopifnot(nrow(ages) == 30 * (24 + 29), all(ages$age %in% 2:31),
          all(abs(tapply(ages$value, ages$observation_id, sum) - 1) < .0001),
          all(ages$sampling_time[ages$type == "index"] == 7/12),
          all(ages$sampling_time[ages$type == "catch"] == 8/12),
          length(unique(ages$year[ages$type == "catch"])) == 24,
          length(unique(ages$year[ages$type == "index"])) == 29,
          sum(i$measure == "proportion_at_length") == 2 * nrow(ages),
          all(subset(ages, year == 2024 & type == "index")$sample_size == 2382),
          abs(subset(i, measure == "landings_biomass" & year == 2025)$value - 712.61745) < .00001)
# Table 1 reports the forecast in whole pounds. Unlabelled CSV exports
# from the agency repository instead contain the later sensitivity.
pr <- subset(o, scenario == "projection")
stopifnot(all(pr$year == 2026), all(o$year[o$scenario == "base"] <= 2025),
          abs(pr$value[pr$measure == "total_biomass"] * 2.20462 - 69555961) < 1,
          abs(pr$value[pr$measure == "SSB"] * 2.20462 - 28216051) < 1)
n <- subset(o, measure == "numbers_at_age" & year <= 2025)
r <- subset(o, measure == "recruitment")
stopifnot(all(r$se > 0), all(r$age == 2),
          max(abs(tapply(n$value[n$age == 2], n$year[n$age == 2], sum) - r$value)) < .00001,
          abs(sum(n$value[n$year == 2025]) - 13489154) < 1)
a <- subset(n, sex == "female")
f <- subset(o, measure == "fishing_mortality_at_age" & sex == "female")
wt <- subset(i, measure == "weight_at_age" & sex == "female")
mat <- subset(i, measure == "maturity_at_age")
stopifnot(identical(a$age, f$age), all(a$year == f$year))
ssb <- a$value * exp(-(f$value + .1) * 2/12) * wt$value[match(a$age, wt$age)] * mat$value[match(a$age, mat$age)]
stopifnot(max(abs(tapply(ssb, a$year, sum) - subset(o, measure == "SSB" & year <= 2025)$value)) < .001)
folder <- "source_cache/adfg_sablefish_nsei/adfg_sablefish_nsei_2026/output/tmb"
orig <- readRDS(file.path(folder, "v23_3f_3s_2016_FINAL_2026_Model.RDS"))
fix <- readRDS(file.path(folder, "v23_3f_3s_2016_2024_fixed_FINAL.RDS"))
b <- orig$obj$env$reportenv
# Eight data components in Table 8, separate from the penalty discrepancy.
terms <- c(b$catch_like, b$index_like, b$age_like, sum(b$fsh_len_like), sum(b$srv_len_like))
stopifnot(all(round(terms, 1) == c(15.3,271.3,92.5,83.7,281.7,262.7,446.8,585.6)),
          round(sum(terms), 1) == 2039.6, round(b$obj_fun, 1) == 2075.6,
          identical(orig$obj$env$data$data_srv_age, fix$obj$env$data$data_srv_age),
          fix$obj$env$data$n_srv_age[28] == 794, !identical(orig$obj$env$data$data_srv_waa, fix$obj$env$data$data_srv_waa))
cat("NSEI source and version checks passed.\n")

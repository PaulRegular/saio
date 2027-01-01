source("data-raw/scripts/shared/read_curation_database.R")
id <- "sprfmo_chilean_jack_mackerel_2026"
db <- read_database("database", stock_id = "sprfmo_chilean_jack_mackerel")
run <- read_assessment(id, db)
a <- run$assessment
i <- run$inputs
o <- run$outputs
blank <- function(x) is.na(x) | x == ""
same <- function(x, y, tol = 1e-5) {
  stopifnot(length(x) == length(y), all(abs(x - y) <= tol * pmax(1, abs(y))))
}
stopifnot(a$model_family == "JJM", a$model_version == "SC14 1.06 H1, H2",
          a$is_current, a$is_applied, a$assessment_year == 2026, a$terminal_year == 2026,
          a$inputs_status == "complete", a$outputs_status == "partial",
          grepl("72ff041e737b9ce08bafb29155cd44ff3ee20f99", a$data_url),
          nrow(i) == 11411L, nrow(o) == 16873L, all(o$year %in% 1970:2026))

# 1.06.dat has raw frequencies. Northern survey frequencies change scale.
fish <- subset(i, type == "catch" & measure == "frequency_at_age")
lens <- subset(i, measure == "frequency_at_length")
ages <- subset(i, type == "index" & measure == "frequency_at_age")
indices <- subset(i, measure == "relative_biomass_index")
land <- subset(i, measure == "catch_biomass")
stopifnot(nrow(fish) == 106 * 12, nrow(lens) == 55 * 41, nrow(ages) == 25 * 12,
          all(fish$fleet != "FarNorth"), all(lens$fleet == "FarNorth"),
          identical(sort(unique(as.numeric(lens$length_bin))), as.numeric(10:50)),
          all(c(fish$sample_size, lens$sample_size, ages$sample_size) > 0),
          all(c(fish$basis, lens$basis, ages$basis) == "native_frequency"),
          all(land$unit == "thousand tonnes"), nrow(land) == 228,
          all(grepl("Projected", land$notes[land$year == 2026])),
          all(grepl("Preliminary", land$notes[land$year == 2025])))
same(land$value[land$year == 2026], c(108.7796, 797.7173, 110, 85))
same(fish$value[fish$year == 1980 & fish$fleet == "N_Chile" & fish$age == 1], 2538301)
same(sort(unique(fish$year[fish$fleet == "Offshore_Trawl"])), 2015:2026)
same(sort(unique(ages$year[ages$survey == "Chile_AcousN"])), c(2006, 2007, 2009, 2013:2021, 2023:2026))
same(sort(unique(ages$year[ages$survey == "Chile_AcousCS"])), 2001:2009)
same(ages$value[ages$year == 2026 & ages$age == 2], 2331690)
same(indices$value[indices$year >= 2025 & indices$survey == "Chile_AcousN"], c(3058.843, 642.1313))
same(indices$value[indices$year >= 2008 & indices$survey == "Chile_AcousCS"], c(487, 328))
same(as.vector(table(indices$survey)), c(13, 20, 29, 18, 25, 21))
timing <- c(Chile_AcousCS = 5, Chile_AcousN = 10, Chile_CPUE = 5,
            Peru_Artis_CPUE = 1, Peru_Ind_CPUE = 1, Offshore_CPUE = 5) / 12
same(indices$sampling_time, timing[indices$survey])
same(ages$sampling_time, timing[ages$survey])
same(subset(i, type == "M")$value, rep(.28, 12))
stopifnot(all(i$unit[i$type %in% c("weight", "catch_weight")] == "kg/fish"))

# Corrected offshore weight window, SC14 technical annex.
for (w in list(subset(i, type == "catch_weight" & fleet == "Offshore_Trawl"),
               subset(i, type == "weight" & survey == "Offshore_CPUE"))) {
  m <- tapply(w$value[w$year %in% 2020:2024], w$age[w$year %in% 2020:2024], mean)
  for (year in 2025:2026) same(w$value[w$year == year], as.numeric(m), 1e-6)
}

# Rebuild the historical biomass indicators independently for each stock hypothesis.
w <- subset(i, type == "weight" & blank(survey))$value
p <- subset(i, type == "maturity")$value
same(p, c(.52, rep(1, 11)))
same(w[c(1, 12)], c(.1815, 1.8285))
series <- list(o[blank(o$scenario), ], subset(o, scenario == "H2 South"),
               subset(o, scenario == "H2 Far North"))
grid <- function(x) {
  stopifnot(nrow(x) == 57 * 12, all(x$year == rep(1970:2026, each = 12)), all(x$age == 1:12))
  matrix(x$value, ncol = 12, byrow = TRUE)
}
for (j in 1:3) {
  z <- series[[j]]
  N <- grid(subset(z, measure == "numbers_at_age"))
  all_F <- subset(z, measure == "fishing_mortality_at_age")
  F <- grid(subset(all_F, blank(fleet)))
  fleet_F <- split(subset(all_F, !blank(fleet)), subset(all_F, !blank(fleet))$fleet)
  same(F, Reduce("+", lapply(fleet_F, grid)))
  same(rowMeans(F), subset(z, measure == "mean_fishing_mortality")$value, 2e-5)
  same(rowSums(N), subset(z, measure == "total_numbers")$value)
  same(N[, 1], subset(z, measure == "recruitment")$value)
  if (j == 3) {
    w <- c(.038, .146, .324, .555, .819, 1.1, 1.384, 1.66, 1.922, 2.165, 2.387, 2.588)
    p <- c(0, .37, .98, rep(1, 9))
  }
  M <- if (j == 3) .33 else .28
  ssb <- subset(z, measure == "SSB")
  same(N %*% w, subset(z, measure == "total_biomass")$value, 2e-5)
  same((N * exp(-(F + M) * 9.5 / 12)) %*% (w * p), ssb$value, 2e-5)
  same(ssb$value[ssb$year == 2026], c(6108.87, 6660.55, 4045.85)[j])
  same(ssb$se[ssb$year == 2026], c(973.716, 1152.82, 997.389)[j])
  same(ssb$upr, ssb$value * exp(2 * sqrt(log1p((ssb$se / ssb$value)^2))), 3e-5)
  stopifnot(all(ssb$unit == "thousand tonnes"), all(ssb$lwr < ssb$value),
            all(is.na(all_F$se)), length(fleet_F) == c(4, 3, 1)[j])
}

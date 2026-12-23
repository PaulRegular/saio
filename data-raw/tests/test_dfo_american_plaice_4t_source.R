source("data-raw/scripts/shared/read_curation_database.R")

db <- read_database(database_dir = "database", stock_id = "ck_dfo_platessoides_4t")
x <- read_assessment("dfo_american_plaice_4t_2016", db)
stock <- x$stocks[x$stocks$stock_id == "ck_dfo_platessoides_4t", , drop = FALSE]
events <- x$assessments[x$assessments$stock_id == stock$stock_id, , drop = FALSE]
i <- x$inputs
o <- x$outputs

stopifnot(
  nrow(stock) == 1L,
  stock$authority_stock_id == "4T",
  stock$scientific_name == "Hippoglossoides platessoides",
  stock$common_name == "American plaice",
  nrow(events) == 2L,
  events$is_current[events$assessment_id == "dfo_american_plaice_4t_2016"],
  !events$is_current[events$assessment_id == "dfo_american_plaice_4t_2024_indicators"],
  events$inputs_status[events$assessment_id == "dfo_american_plaice_4t_2016"] == "complete",
  events$outputs_status[events$assessment_id == "dfo_american_plaice_4t_2016"] == "partial"
)

catch <- i[i$type == "catch" & i$measure == "numbers_at_age", , drop = FALSE]
rv <- i[!is.na(i$survey) & i$survey == "DFO Research Vessel Trawl Survey", , drop = FALSE]
sentinel <- i[!is.na(i$survey) & i$survey == "Mobile Gear Sentinel Survey", , drop = FALSE]
weight <- i[i$type == "weight" & i$measure == "weight_at_age", , drop = FALSE]
maturity <- i[i$type == "maturity" & i$measure == "maturity_at_age", , drop = FALSE]
stopifnot(
  nrow(catch) == 40L * 13L,
  identical(sort(unique(catch$year)), 1976:2015),
  identical(sort(unique(catch$age)), as.numeric(4:16)),
  all(catch$unit == "thousand fish"),
  all(catch$fleet == "Commercial fishery"),
  nrow(rv) == 39L * 13L,
  !any(rv$year == 2003),
  all(rv$sampling_time == 0.7083305), all(rv$season == "fall"),
  all(rv$unit == "thousand fish"),
  nrow(sentinel) == 13L * 13L,
  identical(sort(unique(sentinel$year)), 2003:2015),
  all(sentinel$sampling_time == 0.6249975), all(sentinel$season == "summer"),
  nrow(weight) == 40L * 13L,
  weight$value[weight$year == 2003 & weight$age == 16] == 0,
  weight$value[weight$year == 1976 & weight$age == 4] == 0.04750,
  nrow(maturity) == 40L * 13L,
  all(maturity$value >= 0 & maturity$value <= 1),
  maturity$value[maturity$year == 1976 & maturity$age == 4] == 0.350,
  identical(
    maturity$value[maturity$year == 2012][order(maturity$age[maturity$year == 2012])],
    maturity$value[maturity$year == 2015][order(maturity$age[maturity$year == 2015])]
  )
)

# Compare every series in the file's native order, with years within age.
id <- x$assessment$assessment_id
revision <- "38c9dc4be92ce14108af2e4b338a62b305166ecd"
manifest <- read.csv(file.path("data-raw", "provenance", id, "sources.csv"))
native <- subset(manifest, file %in% c("pla16m14p.dat", "pla16m14p.tpl"))
cache <- file.path("source_cache", stock$stock_id, id)
stopifnot(nrow(native) == 2L, all(native$revision == revision),
  endsWith(x$assessment$data_url, paste0(revision, "/pla16m14p.dat")),
  endsWith(x$assessment$model_url, paste0(revision, "/pla16m14p.tpl")),
  all(i$source_type == "native_model"), all(startsWith(i$source_reference, "pla16m14p.dat")),
  identical(x$assumptions$value[x$assumptions$setting == "initial_M_prior_sd"], "0.05"))
for (j in seq_len(nrow(native))) {
  path <- file.path(cache, native$file[j])
  stopifnot(file.size(path) == native$bytes[j],
    as.character(openssl::sha256(readBin(path, "raw", file.size(path)))) == native$sha256[j])
}

check_block <- function(rows, first, years) {
  expected <- scan(file.path(cache, "pla16m14p.dat"), skip = first - 1,
                   nlines = 13, quiet = TRUE)
  z <- rows[order(rows$age, rows$year), ]
  stopifnot(all(z$year == rep(years, 13)), all(z$age == rep(4:16, each = length(years))),
            identical(z$value, expected))
}
check_block(subset(rv, year < 2003), 26, 1976:2002)
check_block(subset(rv, year > 2003), 41, 2004:2015)
check_block(sentinel, 56, 2003:2015)
check_block(catch, 71, 1976:2015)
check_block(weight, 90, 1976:2015)
check_block(maturity, 108, 1976:2015)
small <- subset(catch, value < 0.5)
small <- small[order(small$year), ]
stopifnot(nrow(small) == 7L,
  all(small$year == c(2008, 2009, 2011, 2012, 2013, 2014, 2015)),
  all(small$age == c(4, 4, 4, 4, 4, 16, 14)),
  all(small$value == c(0.28, 0.15, 0.26, 0.33, 0.11, 0.25, 0.12)))

n <- o[o$measure == "numbers_at_age", , drop = FALSE]
total <- o[o$measure == "total_numbers", , drop = FALSE]
recruitment <- o[o$measure == "recruitment", , drop = FALSE]
ssb <- o[o$measure == "SSB", , drop = FALSE]
F <- o[o$measure == "fishing_mortality_at_age", , drop = FALSE]
M <- o[o$measure == "natural_mortality_at_age", , drop = FALSE]
stopifnot(
  nrow(n) == 40L * 13L,
  n$value[n$year == 2015 & n$age == 16] == 804,
  nrow(total) == 40L,
  nrow(recruitment) == 40L,
  all(recruitment$type == "recruitment"),
  n$value[n$year == 2015 & n$age == 4] == 528392,
  all(recruitment$age == 4), all(recruitment$unit == "thousand fish"),
  recruitment$value[recruitment$year == 1976] == 4543000,
  recruitment$value[recruitment$year == 2015] == 397000,
  recruitment$lwr[recruitment$year == 2015] == 182000,
  recruitment$upr[recruitment$year == 2015] == 953000,
  total$value[total$year == 2015] == sum(n$value[n$year == 2015]),
  all(is.na(total$se)), all(is.na(recruitment$se)),
  nrow(ssb) == 40L,
  identical(sort(ssb$year), 1976:2015),
  all(ssb$source_type[ssb$year < 2015] == "official_table"),
  ssb$source_type[ssb$year == 2015] == "official_document",
  ssb$value[ssb$year == 1976] == 426000,
  ssb$value[ssb$year == 2015] == 55023,
  ssb$lwr[ssb$year == 2015] == 42000,
  ssb$upr[ssb$year == 2015] == 76000,
  all(is.na(c(F$age, M$age))),
  all(c(F$source_type, M$source_type, recruitment$source_type) == "official_table"),
  all(grepl("Figure 4 text table", c(F$source_reference, M$source_reference))),
  F$value[F$age_group == "10+" & F$year == 1991] == 0.2937,
  F$value[F$age_group == "10+" & F$year == 2015] == 0.0019,
  F$value[F$age_group == "4-9" & F$year == 2015] == 0.0001,
  all(F$value > 0), all(M$value > 0),
  all(table(F$age_group, F$year) == 1), all(table(M$age_group, M$year) == 1),
  nrow(F) == 80L, nrow(M) == 80L,
  M$value[M$age_group == "4-9" & M$year == 1976] > 0.64,
  M$value[M$age_group == "4-9" & M$year == 1976] < 0.71,
  M$value[M$age_group == "10+" & M$year == 2015] > 0.70,
  M$value[M$age_group == "10+" & M$year == 2015] < 0.80
)

for (series in list(F, M, recruitment, ssb)) {
  stopifnot(setequal(series$year, 1976:2015), all(is.na(series$se)),
            all(series$lwr <= series$value & series$value <= series$upr),
            all(grepl("95% credible", series$notes, fixed = TRUE)))
}

indicator <- read_assessment("dfo_american_plaice_4t_2024_indicators", db)
stopifnot(
  nrow(indicator$outputs) == 1L,
  indicator$outputs$measure == "relative_biomass_index",
  indicator$outputs$year == 2024,
  indicator$outputs$value == 1.25,
  indicator$outputs$unit == "kg/tow"
)

cat("4T American plaice source coverage, provenance, and output checks passed.\n")

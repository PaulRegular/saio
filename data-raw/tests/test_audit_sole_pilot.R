# From the SAIO root with the source cache and pdftools. Read each large table once.
source("data-raw/scripts/shared/read_curation_database.R")
ids <- c("afsc_yellowfin_sole_ebs_2024", "dfo_petrale_bc_2024")
tables <- .saio_local_tables("database")
read_pair <- function(table) tables$read(table, ids, "assessment_id")
inputs <- read_pair("inputs")
outputs <- read_pair("outputs")
assumptions <- read_pair("assumptions")

setting <- function(a, key) {
  value <- a$value[a$setting == key]
  stopifnot(length(value) == 1L)
  value
}

# AFSC BSAI_YFS m23_0_2024, a86ab6f861163c24d4514f6c9fec4e74367ed911.
# Source line numbers refer to this archived version only.
path <- file.path("source_cache", "afsc_yellowfin_sole_ebs", ids[1])
dat <- readLines(file.path(path, "native/yfs_2024_EBSNBS_VAST.dat"))
report <- readLines(file.path(path, "native/fm.rep"))
safe <- pdftools::pdf_text(file.path(path, "BSAIyfin_SAFE_2024.pdf"))
block <- function(lines, rows) as.matrix(read.table(text = lines[rows], header = FALSE))
i <- subset(inputs, assessment_id == ids[1])
o <- subset(outputs, assessment_id == ids[1])
a <- subset(assumptions, assessment_id == ids[1])
w <- subset(i, measure == "weight_at_age")
years <- 1954:2024
stopifnot(all(block(report, 260) == years), all(grepl("grams", safe[49:50])),
  nrow(w) == 8520L, all(w$basis == "g_per_fish"), all(w$unit == "g/fish"),
  grepl("grams", setting(a, "weights")),
  block(dat, 630) == 5, grepl("4/12", setting(a, "SSB_definition"), fixed = TRUE))

# Match by year and age, retaining zero weights and the terminal age 20+.
surface <- function(z, expected, unit) {
  stopifnot(identical(dim(expected), c(71L, 20L)), nrow(z) == length(expected),
    !anyDuplicated(z[c("year", "age")]), all(z$year %in% years), all(z$age %in% 1:20),
    all(z$unit == unit), all(z$value == expected[cbind(z$year - 1953, z$age)]))
}
surface(subset(i, measure == "maturity_at_age" & sex == "female"),
  block(dat, 541:611), "proportion")
fixed <- subset(i, type == "M")
estimated <- subset(o, measure == "natural_mortality_at_age")
stopifnot(all(fixed$sex == "female"), all(fixed$unit == "per year"),
  identical(sort(as.integer(fixed$age)), 1:20), all(fixed$value == block(report, 1139)[1]),
  all(estimated$sex == "male"))
surface(estimated, matrix(block(report, 1141)[1], 71, 20), "per year")
fishery <- block(dat, 93:163)
for (s in c("female", "male")) {
  female <- s == "female"
  surface(subset(w, sex == s & type == "catch_weight" & fleet == "Fishery"),
    fishery[, if (female) 1:20 else 21:40], "g/fish")
  surface(subset(w, sex == s & type == "weight" & is.na(survey)),
    block(dat, if (female) 393:463 else 466:536), "g/fish")
  surface(subset(w, sex == s & survey == "EBS_NBS_VAST"),
    block(dat, if (female) 244:314 else 319:389), "g/fish")
  states <- subset(o, sex == s & measure %in% c("numbers_at_age", "fishing_mortality_at_age"))
  stopifnot(all(states$age_group[states$age == 20] == "20+"))
  surface(subset(states, measure == "numbers_at_age"),
    block(report, if (female) 1485:1555 else 1557:1627), "billion fish")
  surface(subset(states, measure == "fishing_mortality_at_age"),
    block(report, if (female) 993:1063 else 1065:1135), "per year")
}

annual <- function(z, years, expected, unit = "thousand t") {
  z <- z[order(z$year), ]
  stopifnot(identical(z$year, years), all(z$unit == unit),
    length(expected) == nrow(z), all(z$value == as.numeric(expected)))
}
annual(subset(i, fleet == "Fishery" & measure == "total_biomass"), years, block(dat, 20))
vast <- subset(i, survey == "EBS_NBS_VAST" & measure %in% c("total_biomass", "index_sd"))
index_years <- as.integer(block(dat, 173))
stopifnot(identical(index_years, c(1982:2019, 2021:2024)),
  all(vast$sampling_time[vast$measure == "total_biomass"] == (block(dat, 175)[1] - 1) / 12))
annual(subset(vast, measure == "total_biomass"), index_years, block(dat, 178))
annual(subset(vast, measure == "index_sd"), index_years, block(dat, 182))

annual(subset(o, measure == "recruitment" & age == 1), years,
  block(report, 2349:2419)[, 2], "billion fish")
annual(subset(o, survey == "EBS_NBS_VAST" & measure == "q"), index_years,
  block(report, 2421:2462)[, 2], "index multiplier")

# SAFE Tables 4.10 and 4.19 put the current model's biomass and interval
# last. The report prints whole tonnes, truncating some SSB values.
for (measure_name in c("total_biomass", "SSB")) {
  pages <- if (measure_name == "SSB") 53:54 else 41:42
  lines <- trimws(unlist(strsplit(safe[pages], "\n")))
  rows <- grep("^(19|20)[0-9]{2} +", lines, value = TRUE)
  fields <- strsplit(gsub(",", "", rows), " +")
  printed <- t(vapply(fields, function(x) as.numeric(tail(x, 3)), numeric(3)))
  z <- subset(o, measure == measure_name)
  z <- z[order(z$year), ]
  stopifnot(identical(as.integer(vapply(fields, "[", "", 1)), years),
    identical(z$year, years), all(z$unit == "thousand t"),
    all(abs(1000 * as.matrix(z[c("value", "lwr", "upr")]) - printed) < 1))
}

check_value <- function(z, expected, units) {
  stopifnot(nrow(z) == 1L, z$value == expected, z$unit == units)
}

# BC petrale, Mazur supplement (doi:10.5281/zenodo.17236771), E.1 fixed
# NatM, von Bertalanffy K and female logistic parameters, then E.2 observations.
i <- subset(inputs, assessment_id == ids[2])
o <- subset(outputs, assessment_id == ids[2] & (is.na(scenario) | !nzchar(scenario)))
a <- subset(assumptions, assessment_id == ids[2])
stopifnot(grepl("0.154286", setting(a, "parameter_activation"), fixed = TRUE),
  grepl("0[.]163932.*0[.]233281", setting(a, "growth")),
  grepl("5[.]70414.*-0[.]769906", setting(a, "maturity")),
  setting(a, "spawning_time") == "0", setting(a, "plus_group") == "22")
catch <- subset(i, fleet == "Fishery" & measure == "total_biomass")
check_value(subset(catch, year == 1938), 47.8066, "t")
check_value(subset(catch, year == 2023), 769.314, "t")
check_value(subset(i, measure == "ageing_error_sd" & age == 10), 1.07, "years")
survey_ids <- c("QCS_SYNOPTIC", "HS_SYNOPTIC", "WCVI_SYNOPTIC")
for (j in seq_along(survey_ids)) {
  z <- subset(i, survey == survey_ids[j] & year == c(2023, 2023, 2022)[j])
  check_value(subset(z, measure == "total_biomass"), c(896.8, 579.859, 979.841)[j], "t")
  check_value(subset(z, measure == "log_index_sd"), c(.0948831, .133556, .119346)[j], "log SD")
}
qcs <- subset(i, survey == "QCS_SYNOPTIC" & measure == "proportion_at_age" &
  year == 2019 & age == 22)
stopifnot(all(qcs$sample_size == 83.7122), all(abs(qcs$sampling_time - 5/12) < 1e-12))
check_value(subset(qcs, sex == "female"), .017031, "proportion")
check_value(subset(qcs, sex == "male"), .0110441, "proportion")

# Independently summarize the public gftrends trajectories. Keep the three
# full-ensemble entries from SAR 2025/002 Table 1, p. 6 separate.
path <- "source_cache/dfo_petrale_bc/supporting_sources"
draws <- readRDS(file.path(path, "ssb_posterior_2024.rds"))
ssb <- subset(o, measure == "SSB")
ssb <- ssb[order(ssb$year), ]
q <- t(vapply(split(draws$b, draws$year), quantile, numeric(3),
  probs = c(.025, .5, .975), type = 7))
stopifnot(nrow(draws) == 174000L, all(table(draws$iter, draws$year) == 1L),
  identical(ssb$year, 1938:2024), identical(as.integer(rownames(q)), ssb$year),
  all(ssb$sex == "female" & ssb$unit == "t"),
  all(abs(q - as.matrix(ssb[c("lwr", "value", "upr")])) < 1e-7))
sar <- pdftools::pdf_text(file.path(path, "science_advisory_report_2025_002.pdf"))
rows <- trimws(strsplit(sar[6], "\n")[[1]])
for (key in c("published_terminal_SSB", "Bmsy", "Fmsy")) {
  label <- switch(key, published_terminal_SSB = "B2024", Bmsy = "BMSY", Fmsy = "FMSY")
  printed <- grep(paste0("^", label, " +"), rows, value = TRUE)
  z <- subset(o, measure == key)
  stopifnot(length(printed) == 1L, nrow(z) == 1L, z$year == 2024,
    z$source_type == "official_table", z$unit == (if (key == "Fmsy") "per year" else "t"),
    identical(c(z$lwr, z$value, z$upr), as.numeric(strsplit(gsub(",", "", printed), " +")[[1]][-1])))
}
cat("Yellowfin and petrale sole source checks passed.\n")

# Run from the SAIO root after applying the ICES 2026 supplement.
source("data-raw/scripts/shared/recover_ices_europe_2026.R")
base_path <- Sys.getenv("SAIO_EU_REVIEW_ROOT", ".")
read_cases <- function(table) {
  path <- file.path("database", paste0(table, ".csv"))
  rg <- Sys.which("rg")
  if (nzchar(rg) && file.size(path) > 5e7) {
    ids <- as.vector(rbind("-e", unname(eu_2026_ids)))
    records <- system2(rg, c("-F", "--no-heading", "-N", "--color", "never",
                            ids, path), stdout = TRUE)
    stopifnot(length(records) > 0L, is.null(attr(records, "status")))
    z <- read.csv(text = paste(c(readLines(path, n = 1L), records), collapse = "\n"),
                  na.strings = c("", "NA"), check.names = FALSE)
  } else {
    z <- read.csv(path, na.strings = c("", "NA"), check.names = FALSE)
  }
  z[z$assessment_id %in% eu_2026_ids, , drop = FALSE]
}
tables <- c("assessments", "assumptions", "inputs", "outputs")
db <- setNames(lapply(tables, read_cases), tables)
import <- eu_2026_recovery(db, base_path)
key <- function(v, table) {
  k <- switch(table,
    inputs = c("type", "measure", "year", "age", "survey", "fleet", "basis"),
    outputs = c("type", "measure", "year", "age", "survey", "fleet", "scenario"),
    assumptions = c("component", "setting", "survey"), assessments = character())
  do.call(paste, c(v[c("assessment_id", k)], sep = "\r"))
}
check_rows <- function(table, x) {
  actual <- db[[table]]
  k <- key(x, table)
  a <- key(actual, table)
  at <- match(k, a)
  stopifnot(!anyNA(at), !anyDuplicated(k), sum(a %in% k) == length(k))
  for (column in names(x)) {
    y <- x[[column]]
    z <- actual[[column]][at]
    if (is.numeric(y) && is.numeric(z)) {
      stopifnot(isTRUE(all.equal(y, z, tolerance = 1e-10, check.attributes = FALSE)))
    } else if (!identical(as.character(y), as.character(z))) {
      stop("Mismatch in ", table, " ", column)
    }
  }
}
for (tab in c("inputs", "outputs", "assumptions")) check_rows(tab, import[[tab]])
for (tab in names(import$revised)) check_rows(tab, import$revised[[tab]])
stopifnot(nrow(import$inputs) == 2873L, nrow(import$outputs) == 2790L,
          nrow(import$revised$outputs) == 3266L,
          all(is.finite(import$revised$outputs$se) & import$revised$outputs$se > 0),
          all(grepl("log scale", import$revised$outputs$notes)))
# Independent checks on the printed PDF cells, starting years and plus groups.
pl <- subset(db$outputs, assessment_id == eu_2026_ids[["plaice"]])
tu <- subset(db$outputs, assessment_id == eu_2026_ids[["turbot"]])
ti <- subset(db$inputs, assessment_id == eu_2026_ids[["turbot"]])
cell <- function(x, label, yr, a) {
  v <- x$value[which(x$measure == label & x$year == yr & x$age == a)]
  stopifnot(length(v) == 1L)
  v
}
N <- "numbers_at_age"
Fage <- "fishing_mortality_at_age"
stopifnot(cell(pl, N, 1980, 1) == 53377, cell(pl, N, 2025, 7) == 6532,
  cell(pl, Fage, 2025, 4) == 0.40197049,
  cell(tu, N, 2025, 8) == 159, cell(tu, Fage, 2025, 7) == 0.233,
  cell(tu, "predicted_catch", 1981, 2) == 303.88,
  cell(tu, "weight_at_age", 2025, 8) == 2.79,
  cell(tu, "catch_weight_at_age", 1981, 8) == 6.37,
  nrow(subset(ti, type == "index" & survey == "BTS+COAST")) == 240L,
  nrow(subset(ti, type == "index" & survey == "BSAS")) == 56L,
  nrow(subset(ti, type == "catch" & measure == N & year == 2002)) == 0L,
  cell(subset(ti, type == "catch"), N, 2025, 3) == 563.904,
  cell(subset(ti, survey == "BTS+COAST"), N, 1991, 2) == 65.17,
  cell(subset(ti, survey == "BSAS"), N, 2025, 1) == 19542)
# The source values are rounded, so compare modelled annual biomass in tonnes
# against the independent kg-per-fish and thousand-fish surfaces at 1% tolerance.
n <- subset(tu, measure == N, c(year, age, value))
wt <- subset(tu, measure == "weight_at_age", c(year, age, value))
both <- merge(n, wt, by = c("year", "age"))
reconstructed <- tapply(both$value.x * both$value.y, both$year, sum)
b <- subset(tu, measure == "total_biomass")
stopifnot(max(abs(reconstructed[as.character(b$year)] / b$value - 1)) < 0.01)
# Check printed and native survey representations independently.
so <- subset(db$inputs, assessment_id == eu_2026_ids[["sole"]])
sa <- subset(so, type == "index" & measure == N & source_type == "native_model")
stopifnot(nrow(sa) == 388L, nrow(subset(sa, survey == "SAM Q4Solesurvey" & year == 2025)) == 9L,
  max(sa$age[sa$survey == "SAM Gillnetters"]) == 8L,
  abs(cell(subset(sa, survey == "SAM Q4Solesurvey"), N, 2004, 1) - 4332.1125) < 1e-6,
  cell(subset(so, survey == "Q4Solesurvey1-9+"), N, 2004, 1) == 4237.763,
  nrow(subset(so, measure == "relative_precision_weight")) == 180L)
wi <- subset(db$inputs, assessment_id == eu_2026_ids[["witch"]] & type == "index" &
  measure %in% c(N, "index_by_age_group"))
stopifnot(sum(wi$measure == "index_by_age_group") == 34L,
  all(wi$measure[wi$age == ifelse(wi$survey == "IBTS Q1", 7, 6)] == "index_by_age_group"),
  all(ti$measure[which(ti$survey == "BTS+COAST" & ti$age == 7)] == "index_by_age_group"),
  nrow(wi) == 185L, all(wi$age %in% 2:7),
  abs(cell(subset(wi, survey == "IBTS Q1"), N, 2009, 2) - 23.4975) < 1e-7,
  sum(wi$sampling_time == 0.09221455) == 100L, sum(wi$sampling_time == 0.62754290) == 85L)
li <- subset(db$inputs, assessment_id == eu_2026_ids[["ling"]] & measure == "relative_precision_weight")
stopifnot(nrow(li) == 494L, sum(li$value == 0.1) == 51L,
  all((li$value == 0.1) == ((li$sampling_time == 0.75 & li$year %in% 2021:2023) |
                            (li$sampling_time == 0.25 & li$year %in% 2022:2024))))
wg <- subset(db$inputs, assessment_id == eu_2026_ids[["whiting"]])
stopifnot(sum(wg$sampling_time == 0.835, na.rm = TRUE) == 69L,
  sum(wg$sampling_time == 0.5, na.rm = TRUE) == 26L,
  cell(wg, "landings_fraction_at_age", 1999, 2) == 0.391)
# Independently check the survey plus groups against the archived predictions.
manifest <- read.csv("data-raw/provenance/ices_europe_2026/sources.csv")
line <- subset(manifest, grepl("wit.27.3a47d_2026/run/model.RData", file, fixed = TRUE))
path <- file.path("source_cache", line$file)
stopifnot(nrow(line) == 1L, eu_2026_sha(path) == line$sha256)
archive <- new.env(parent = baseenv())
load(path, envir = archive)
fit <- archive$fit
dat <- fit$data
cfg <- fit$conf
stopifnot(all(cfg$maxAgePlusGroup[1:3] == 1L),
          all(dat$maxAgePerFleet[1:3] == c(10L,7L,6L)),
          all(attr(dat, "fleetNames")[2:3] == c("IBTS-Q1","IBTS+BTSQ3")))
N <- exp(fit$pl$logN)
F <- exp(fit$pl$logF[cfg$keyLogFsta[1,] + 1L, , drop = FALSE])
M <- t(dat$natMor)
for (j in 2:3) {
  rows <- which(dat$aux[,2] == j & is.finite(dat$logobs))
  top <- dat$maxAgePerFleet[j]
  for (h in sort(unique(dat$aux[rows,3]))) {
    r <- rows[dat$aux[rows,3] == h]
    y <- match(dat$aux[r,1],dat$years)
    q <- exp(fit$pl$logFpar[cfg$keyLogFpar[j,h]+1L])
    at_survey <- N[,y] * exp(-(F[,y] + M[,y]) * dat$sampleTimes[j])
    target <- fit$rep$predObs[r]
    single <- abs(log(q * at_survey[h,]) - target)
    grouped <- abs(log(q * colSums(at_survey[h:cfg$maxAge,,drop=FALSE])) - target)
    if (h == top) {
      stopifnot(length(r) == 17L, setequal(dat$aux[r,1], 2009:2025),
                max(grouped) < 1e-10, min(single) > 0.01)
    } else stopifnot(max(single) < 1e-10)
  }
}
cat("WGNSSK chapter tables and four matched native SAM supplements verified.\n")

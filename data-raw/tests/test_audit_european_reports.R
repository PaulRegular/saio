# Run from the SAIO root with the original WGCSE and HAWG reports cached.
source("data-raw/scripts/shared/read_curation_database.R")
ids <- c("ices_haddock_irish_sea_7a_2025", "ices_sole_western_channel_7e_2026",
  "ices_her_27_irls_2026")
db <- .saio_local_tables("database")
inputs <- db$read("inputs", ids, "assessment_id")
outputs <- db$read("outputs", ids, "assessment_id")
assumptions <- db$read("assumptions", ids, "assessment_id")

report <- function(stock, pattern) {
  path <- list.files(file.path("source_cache", stock), pattern, recursive = TRUE, full.names = TRUE)
  stopifnot(length(path) == 1L)
  text <- pdftools::pdf_text(path)
  lapply(strsplit(text, "\n"), function(x) trimws(gsub(" +", " ", x)))
}

# Take the annual rows in the span of PDF pages, checking year labels even
# across page breaks. Some pages end with the start of a different table.
annual <- function(pages, years) {
  x <- grep("^(19|20)[0-9]{2}[*]? ", unlist(pages), value = TRUE)
  rows <- match(years[1], as.integer(substr(x, 1, 4))) - 1L + seq_along(years)
  x <- sub("^([0-9]{4})[*] ", "\\1 ", x[rows])
  z <- as.matrix(read.table(text = x, fill = TRUE, na.strings = c("-", "NA")))
  stopifnot(is.numeric(z), all(z[, 1] == years))
  z
}

# A printed NA is a checked missing value. A blank plus group or a negative
# survey sentinel instead denotes a cell absent from the working table.
compare <- function(x, years, ages, values, unit_name, omit = FALSE, tol = 0) {
  expected <- expand.grid(year = years, age = ages)
  stopifnot(nrow(expected) == length(values))
  expected$value <- as.numeric(values)
  expected <- expected[!rep_len(omit, nrow(expected)), ]
  key <- function(z) paste(z$year, z$age)
  stopifnot(!anyDuplicated(key(x)), setequal(key(x), key(expected)), all(x$unit == unit_name))
  target <- expected$value[match(key(x), key(expected))]
  stopifnot(identical(is.na(x$value), is.na(target)),
    all(abs(x$value - target) <= tol, na.rm = TRUE))
}
fish <- "thousand fish"
rate <- "per year"
kg <- "kg per fish"

# WGCSE, Irish Sea haddock, Tables 9.3–9.8. M is the historical proxy
# documented in WKIrish2 Table 6.2.3. The 2025 native estimate is unavailable.
p <- report("ck_ices_wgcse_aeglefinus_cs7a", "^WGCSE_2025_haddock_7a[.]pdf$")
i <- subset(inputs, assessment_id == ids[1])
o <- subset(outputs, assessment_id == ids[1])
y <- 1993:2024
compare(subset(i, type == "weight"), y, 0:5, annual(p[15:16], y)[, 2:7], "kg per fish (inferred)")
compare(subset(i, type == "catch"), y, 0:5, annual(p[16:17], y)[, 2:7], fish)
compare(subset(i, type == "maturity"), y, 0:5, annual(p[21:22], y)[, 2:7], "proportion")
compare(subset(i, type == "M"), NA, 0:5, c(2.44, .918, .621, .494, .424, .38), rate)
index <- function(name, span, years, ages) {
  z <- annual(p[span], years)
  compare(subset(i, survey == name), years, ages, z[, -1], "survey index (unit unresolved)")
}
index("NIGFS-WIBTS-Q1", 17:18, y, 1:5)
index("NIGFS-WIBTS-Q4", 18:19, 1994:2024, 0:4)
index("NI-MIK", 19:20, 1994:2024, 0)
index("UK-FSPW", 21, 2005:2024, 1:5)
z <- annual(p[23:24], y)
summary_series <- function(name, col, unit_name, age = NA, tol = 0) {
  compare(subset(o, measure == name & year %in% y), y, age, z[, col], unit_name, tol = tol)
}
summary_series("recruitment", 3, fish, 0)
summary_series("SSB", 6, "tonnes")
summary_series("landings", 8, "tonnes")
summary_series("discards", 9, "tonnes")
summary_series("Fbar", 11, rate)

# WGCSE, Western Channel sole, Tables 21.2–4, 21.6, 21.8–11.
p <- report("ck_ices_wgsce_solea_is7e", "^21 - Sole in 7e[.]pdf$")
i <- subset(inputs, assessment_id == ids[2])
o <- subset(outputs, assessment_id == ids[2])
y <- 1969:2025
compare(subset(i, type == "catch" & fleet == "Landings"), y, 2:12, annual(p[18:19], y)[, 2:12], fish)
compare(subset(i, type == "catch_weight"), y, 2:12, annual(p[20:21], y)[, 2:12], kg)
compare(subset(i, type == "weight"), y, 2:12, annual(p[22:23], y)[, 2:12], kg)
compare(subset(i, type == "M"), NA, 2:12, rep(.1, 11), rate)
compare(subset(i, type == "maturity"), NA, 2:12, c(.14, .45, .88, .98, rep(1, 7)), "proportion")
raw <- subset(i, survey == "UK-CBT-late" & year == 2025)
compare(subset(raw, measure == "effort"), 2025, NA, 12.35163, "source effort units (scale not stated)")
compare(subset(raw, measure == "numbers_at_age" & age == 14), 2025, 14, 6.23 / 12.35163,
  "source index scale per effort unit (scale multiplier not stated)", tol = 1e-12)
n <- annual(p[39:40], y)
compare(subset(o, measure == "numbers_at_age"), y, 2:12, n[, 2:12], fish)
compare(subset(o, measure == "total_numbers"), y, NA, n[, 13], fish)
compare(subset(o, measure == "fishing_mortality_at_age"), y, 2:12, annual(p[41:42], y)[, 2:12], rate)
# The annual SAG series preserve more precision than the printed estimates.
z <- annual(p[43:44], y)
summary_series("recruitment", 2, fish, 2, tol = .5)
summary_series("total_biomass", 3, "tonnes", tol = .5)
summary_series("SSB", 4, "tonnes", tol = .5)
summary_series("Fbar", 7, rate, tol = .0005)

# HAWG, Celtic Sea herring, Tables 6.6.1.1–4, ages in winter rings.
p <- report("ices_her_27_irls", "^ices_hawg_2026_full_report[.]pdf$")
i <- subset(inputs, assessment_id == ids[3])
o <- subset(outputs, assessment_id == ids[3])
y <- 1958:2025
compare(subset(i, type == "M"), NA, 1:9, c(.767, .385, .356, .339, .319, .314, .307, .307, .307), rate)
compare(subset(i, type == "maturity"), NA, 1:9, c(.5, rep(1, 8)), "proportion")
for (kind in c("catch_weight", "weight")) {
  span <- if (kind == "catch_weight") 387:389 else 389:391
  w <- annual(p[span], y)[, 2:10]
  stopifnot(identical(which(is.na(as.vector(w))), length(w))) # 2025 age 9+ blank
  compare(subset(i, type == kind), y, 1:9, w, kg, is.na(w))
}
catch <- annual(p[392:394], y)
compare(subset(i, measure == "numbers_at_age" & type == "catch"), y, 1:9, catch[, 2:10], fish)
compare(subset(i, measure == "total_biomass"), y, NA, catch[, 11], "tonnes")
compare(subset(i, measure == "relative_standard_error"), y, NA, rep(.2, length(y)), "coefficient of variation")
s <- annual(p[395], 2002:2025)
s <- s[s[, 2] >= 0, ]
survey_data <- subset(i, survey == "Celtic Sea Pelagic Ecosystem Survey (CSHAS)")
compare(subset(survey_data, measure == "total_numbers"), s[, 1], NA, s[, 2], fish)
compare(subset(survey_data, measure == "abundance_index_cv"), s[, 1], NA, s[, 3], "coefficient of variation")
compare(subset(survey_data, measure == "numbers_at_age"), s[, 1], 2:7, s[, 4:9], fish, s[, 4:9] < 0)
z <- annual(p[397:399], y)
summary_series("total_catch", 2, "tonnes")
summary_series("SSB", 3, "tonnes")
summary_series("total_biomass", 4, "tonnes")
summary_series("Fbar", 5, rate)
summary_series("recruitment", 6, fish)
# The report itself disagrees on 2019 acoustic numbers and 2025 catch.
stopifnot(s[s[, 1] == 2019, 4] == 98229, s[s[, 1] == 2019, 2] == 8873,
  catch[y == 2025, 11] == 987, z[y == 2025, 2] == 687)

setting_is <- function(id, key, expected) {
  row <- subset(assumptions, assessment_id == id & setting == key)
  stopifnot(nrow(row) == 1L, row$value == expected)
}
setting_is(ids[1], "model_family", "Single-fleet ASAP")
setting_is(ids[1], "fbar_ages", "2-4")
setting_is(ids[2], "Fbar_ages", "3-9")
setting_is(ids[2], "tuning_age_range", "3-11")
setting_is(ids[3], "Fbar_ages", "2-5 winter rings")
setting_is(ids[3], "tuning_ages", "2-7 winter rings")
setting_is(ids[3], "survey_exclusions", "2004, 2017, and 2024")
cat("European report checks passed.\n")

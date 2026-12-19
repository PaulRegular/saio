# Source comparisons for the 2025 West Coast SS3 assessments.
# Run from the SAIO root with the cached reports and pdftools.
source("data-raw/scripts/shared/read_curation_database.R")
ids <- c("joint_hake_coastal_2025", "noaa_sablefish_pacific_coast_2025")
outputs <- .saio_local_tables("database")$read("outputs", ids, "assessment_id")

check_ages <- function(rows, years, expected, unit_name) {
  stopifnot(!anyDuplicated(rows[c("year", "age")]), nrow(rows) == length(expected),
    nrow(expected) == length(years), all(rows$unit == unit_name),
    all(rows$age %in% (seq_len(ncol(expected)) - 1L)))
  at <- cbind(match(rows$year, years), rows$age + 1L)
  stopifnot(all(rows$value == expected[at]))
}

# Hake Tables 17-19, pp. 106-111. Historical column medians are distinct
# from future projections. The exploitation percentage is not instantaneous F.
cache <- file.path("source_cache/joint_hake_coastal", ids[1])
pages <- pdftools::pdf_text(file.path(cache, "assessment_2025.pdf"))
hake <- subset(outputs, assessment_id == ids[1])
measures <- c("numbers_at_age", "biomass_at_age", "exploitation_fraction_at_age")
for (j in 1:3) {
  first <- c(106, 108, 110)[j]
  lines <- trimws(unlist(strsplit(pages[first:(first + 1)], "\n")))
  rows <- grep("^(19|20)[0-9]{2} +[0-9]", lines, value = TRUE)
  table <- as.matrix(read.table(text = gsub(",", "", rows)))
  table <- table[table[, 1] <= 2024, ]
  stopifnot(identical(as.integer(table[, 1]), 1966:2024), ncol(table) == 22L)
  check_ages(subset(hake, measure == measures[j]), 1966:2024, table[, -1],
    c("million fish", "thousand t", "percent")[j])
}
fit <- readRDS(file.path(cache, "fims_reference/pacific_hake.RDS"))
for (name in c("SSB", "recruitment", "fishing_mortality_intensity")) {
  z <- subset(hake, measure == name)
  expected <- switch(name, SSB = fit$spawning_biomass, recruitment = fit$recruitment,
    fishing_mortality_intensity = exp(fit$log_Fmort))
  stopifnot(identical(sort(z$year), 1966:2024),
    all(abs(z$value - expected[as.character(z$year)]) < 1e-7))
}

# Sablefish Report.sso, NUMBERS_AT_AGE and F_AT_AGE. Restrict the comparison
# to the historical fit plus the reported forecasts and keep all six fleets.
cache <- file.path("source_cache/noaa_sablefish_pacific_coast", ids[2])
report <- readLines(file.path(cache, "2025_sablefish_model_files/Report.sso"), warn = FALSE)
sable <- subset(outputs, assessment_id == ids[2])
stopifnot(startsWith(report[14047], "NUMBERS_AT_AGE "),
  startsWith(report[15836], "F_AT_AGE "))
numbers <- read.table(text = grep(" B (TIME|FORE) ", report[14049:14644], value = TRUE))
mortality <- read.table(text = grep(" (TIME|FORE) ", report[15838:17613], value = TRUE))
fleets <- c("Trawl", "Hook-and-line", "Pot", "Trawl discard", "Hook-and-line discard", "Pot discard")
for (s in 1:2) {
  z <- subset(sable, sex == c("female", "male")[s])
  n <- numbers[numbers$V3 == s, ]
  stopifnot(identical(n$V8, 1890:2036), all(n$V12 == ifelse(n$V8 <= 2024, "TIME", "FORE")))
  check_ages(subset(z, measure == "numbers_at_age"), n$V8, as.matrix(n[13:83]), "thousand fish")
  for (j in seq_along(fleets)) {
    f <- mortality[mortality$V2 == j & mortality$V3 == s, ]
    stopifnot(identical(f$V5, n$V8), identical(f$V7, n$V12))
    check_ages(subset(z, measure == "fishing_mortality_at_age" & fleet == fleets[j]),
      f$V5, as.matrix(f[8:78]), "yr-1")
  }
}
cat("Hake posterior summaries and sablefish historical and forecast age series matched.\n")

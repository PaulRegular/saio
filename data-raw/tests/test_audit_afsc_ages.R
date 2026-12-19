# Compare beginning-year numbers by sex, year and age against the archived
# production reports. Run at the SAIO root with the source cache and pdftools.
source("data-raw/scripts/shared/read_curation_database.R")
ids <- c("afsc_alaska_plaice_bsai_2024", "afsc_arrowtooth_flounder_bsai_2022",
  "afsc_atka_mackerel_bsai_2024", "afsc_northern_rock_sole_ebs_2024",
  "afsc_pollock_ai_2024", "afsc_pop_bsai_2024")
outputs <- .saio_local_tables("database")$read("outputs", ids, "assessment_id")
cache <- file.path("source_cache", sub("_[0-9]{4}$", "", ids), ids)

check_numbers <- function(id, sex_name, years, ages, values, unit_name) {
  z <- subset(outputs, assessment_id == id & sex == sex_name &
    measure == "numbers_at_age" & year %in% years)
  stopifnot(nrow(z) == length(years) * length(ages),
    !anyDuplicated(z[c("year", "age")]), all(z$age %in% ages),
    nrow(values) == length(years), ncol(values) == length(ages),
    all(z$unit == unit_name),
    all(z$value == values[cbind(match(z$year, years), match(z$age, ages))]))
}

# Alaska plaice Model 24.1b, NUMBERS_AT_AGE. Exclude mid-year and projections.
ss <- readLines(file.path(cache[1], "native/Report.sso"))
stopifnot(startsWith(ss[2564], "NUMBERS_AT_AGE "))
begin <- read.table(text = grep(" B TIME ", ss[2566:2825], value = TRUE))
for (s in 1:2) {
  z <- begin[begin$V3 == s, ]
  stopifnot(identical(z$V8, 1975:2024))
  check_numbers(ids[1], c("female", "male")[s], z$V8, 0:25,
    as.matrix(z[13:38]), "million fish")
}

# For searchable SAFE tables, verify years before joining panels or
# dropping any trailing total and percentage columns.
panel <- function(page, years, n) {
  lines <- trimws(strsplit(page, "\n")[[1]])
  rows <- grep("^(19|20)[0-9]{2} +", lines, value = TRUE)
  fields <- strsplit(gsub(",", "", rows), " +")
  stopifnot(identical(as.integer(vapply(fields, "[", "", 1)), years))
  t(vapply(fields, function(x) as.numeric(x[1 + seq_len(n)]), numeric(n)))
}

# Arrowtooth Table 6.16 splits each sex across ages 1-10 and 11-21+.
pdf <- pdftools::pdf_text(file.path(cache[2], "BSAIatf_SAFE_2022.pdf"))
for (s in c("female", "male")) {
  page <- if (s == "female") 50 else 52
  values <- cbind(panel(pdf[page], 1976:2022, 10), panel(pdf[page + 1], 1976:2022, 11))
  check_numbers(ids[2], s, 1976:2022, 1:21, values, "thousand fish")
}

# Atka Tables 17.15 and 17.16 are embedded images. The final historical
# row precedes the separate projection selectivity row in Table 17.15.
check_numbers(ids[3], "combined", 2024, 1:11,
  rbind(c(447, 333, 372, 146, 159, 45, 53, 20, 17, 4, 22)), "million fish")
sel <- c(.002, .034, .284, .635, .648, .652, .698, .864, 1, .737, .737)
f <- subset(outputs, assessment_id == ids[3] & year == 2024 &
  measure == "fishing_mortality_at_age")
stopifnot(identical(sort(f$age), 1:11), all(f$unit == "per year"),
  all(abs(f$value - .264 * sel[f$age]) < 1e-10)) # Full selection F, Table 17.20

# Northern rock sole Tables 8.23 and 8.24, final Model 24.2.
pdf <- pdftools::pdf_text(file.path(cache[4], "BSAIrocksole_SAFE_2024.pdf"))
check_numbers(ids[4], "female", 1975:2024, 1:20, panel(pdf[46], 1975:2024, 20), "million fish")
check_numbers(ids[4], "male", 1975:2024, 1:20, panel(pdf[47], 1975:2024, 20), "million fish")

# AI pollock Table 1A.21 reports billions, unlike age-1 recruitment in millions.
pdf <- pdftools::pdf_text(file.path(cache[5], "AIpollock_SAFE_2024.pdf"))
check_numbers(ids[5], "combined", 1978:2024, 1:15, panel(pdf[47], 1978:2024, 15), "billion fish")

# Pacific ocean perch Model 24 exports a 40+ group despite a 46+ model boundary.
pop <- dget(file.path(cache[6], "additional_sources/afsc_pop_bsai/native/m_24_2_reweighted.rdat"))
stopifnot(identical(as.integer(rownames(pop$natage)), 1960:2024),
  identical(as.integer(colnames(pop$natage)), 3:40))
check_numbers(ids[6], "combined", 1960:2024, 3:40, pop$natage, "million fish")
cat("Six AFSC assessments matched the source numbers at age.\n")

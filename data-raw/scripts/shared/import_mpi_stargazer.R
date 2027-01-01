# Run from the SAIO root. Add --write to append all three stock assessments.
# The 2026 Plenary reports different last assessment years for STA 3, 5 and 7.
file <- "source_cache/shared/mpi_plenary_2026_v3/Fisheries-Assessment-Plenary-May-2026-Volume-3.pdf"
url <- "https://fs.fish.govt.nz/Doc/26243/Fisheries-Assessment-Plenary-May-2026-Volume-3.pdf.ashx"
stopifnot(digest::digest(readBin(file, "raw", file.size(file)), serialize = FALSE, algo = "sha256") ==
            "2cc34cfbb453287c5a4c05f3266dc8bb2b283ba9b3e94c498bc19bfe0c9d868b")
chapter <- pdftools::pdf_text(file)[460:485]
lines <- strsplit(paste(chapter, collapse = "\n"), "\n", fixed = TRUE)[[1]]
stopifnot(grepl("STARGAZER", lines[1]))

stock <- paste0("mpi_stargazer_sta", c(3, 5, 7))
area <- c("East coast South Island", "Southland and Sub-Antarctic (FMAs 5 and 6)",
          "Challenger, west coast South Island")
year <- c(2025, 2017, 2026)
last <- year - 1L
id <- paste(stock, year, sep = "_")
stocks <- data.frame(
  stock_id = stock, charbonneau_id = NA, authority = "Fisheries New Zealand",
  authority_stock_id = c("STA 3", "STA 5", "STA 7"),
  scientific_name = "Kathetostoma giganteum", common_name = "Giant stargazer",
  area = area, region = "New Zealand", ocean = "Southwest Pacific",
  notes = "Commercial STA can include other Kathetostoma. Section 1.1 estimates over 99% giant stargazer."
)
assessments <- data.frame(
  assessment_id = id, stock_id = stock, assessment_year = year, terminal_year = last,
  estimate_terminal_year = last, assessment_type = "stock status",
  model_family = c("survey indicator", "standardised CPUE", "survey indicator"),
  model_version = c("ECSI winter recruited biomass", "2017 positive catch GLM",
                    "WCSI Kaharoa total biomass"),
  is_current = TRUE, is_applied = TRUE, framework_year = NA,
  assessment_url = url, framework_url = NA, data_url = url, model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = paste("May 2026 Plenary section 5. Official status indicator through fishing year ending",
                last, "as reported for the", year, "assessment. No age-based population estimates.")
)
ref <- "Fisheries New Zealand May 2026 Plenary vol. 3, STA"
settings <- function(i, component, keys, values, where) {
  data.frame(assessment_id = id[i], component = component, fleet = NA, survey = NA,
             sex = NA, region = NA, season = NA, setting = keys, value = values,
             source_reference = paste(ref, where), notes = NA)
}
assumptions <- do.call(rbind, lapply(1:3, function(i) {
  settings(i, "assessment",
    c("stock_indicator", "target_period", "limits", "relative_fishing_pressure"),
    c(assessments$model_version[i], c("1991-2016", "1990-2013", "2005-2017")[i],
      "Soft 50% and hard 25% of the target",
      "Landings divided by the abundance indicator, normalised. Not instantaneous F."),
    paste("section 5,", stocks$authority_stock_id[i]))
}))
assumptions <- rbind(assumptions,
  settings(1, "index", c("recruited_size_cm", "depth_range_m", "strata"),
           c(30, "30-400", "1991 adjusted for unsampled strata 7 and 9"), "Table 6"),
  settings(2, "index", c("target_fleet", "response", "factors", "effort", "error"),
           c("14 core vessels in the base standardisation, distinguish gear change",
             "log positive target catch", "Fishing year, vessel and month",
             "Cubic terms for log number of trawls and duration", "Weibull"),
           "section 4.2, 2014 model extended through 2015-16"),
  settings(3, "index", "area", "Inshore WCSI Kaharoa series, excludes deepwater Tangaroa",
           "section 5, STA 7")
)

# Fixed Table 4 columns, including the continued STA 7 panel. Keep only the
# fishing years in the QMR/MHR series up to each assessment's own endpoint.
number <- function(x) as.numeric(gsub(" ", "", x, fixed = TRUE))
landings <- function(i, rows, left, right) {
  l <- lines[rows]
  years <- as.integer(substr(trimws(l), 1, 4)) + 1L
  value <- number(substr(l, left, right))
  stopifnot(all(years == 1987:2025), all(value > 0))
  data.frame(assessment_id = id[i], type = "catch", measure = "landings_biomass",
    basis = "biomass", fleet = "Commercial STA", survey = NA, year = years,
    year_basis = "model_year", value = value, unit = "t", source_type = "official_table",
    source_reference = paste(ref, "Table 4", stocks$authority_stock_id[i], "landings"),
    transformation = "Fishing year labelled by ending year. No adjustment to reported landings.",
    notes = "QMS aggregate across fleets. Excludes TACC.")[years <= last[i], ]
}
catches <- rbind(landings(1, 206:244, 55, 64), landings(2, 206:244, 95, 104),
                 landings(3, c(253:274, 284:300), 11, 22))
stopifnot(all(tapply(catches$value, catches$assessment_id, sum) == c(25055, 34764, 36878)))

# Table 6 contains both coasts and a second WCSI vessel. Keep trip codes
# and reported components distinct. Never infer missing components by subtraction.
survey <- function(i, label, rows, field) {
  l <- lines[rows]
  parts <- strsplit(trimws(sub("^.*?([0-9]{4} +KAH[0-9]{4} +)", "\\1", l, perl = TRUE)), " +")
  values <- lapply(l, function(x) {
    cells <- strsplit(trimws(sub("^.*?KAH[0-9]{4} +", "", x, perl = TRUE)), "  +")[[1]]
    number(cells[field + 0:1])
  })
  est <- vapply(values, "[", numeric(1), 1L)
  cv <- vapply(values, "[", numeric(1), 2L)
  trip <- vapply(parts, "[", character(1), 2L)
  yr <- as.integer(vapply(parts, "[", character(1), 1L))
  stopifnot(all(startsWith(trip, "KAH")), all(est > 0), all(cv > 0))
  d <- data.frame(assessment_id = id[i], type = "index", measure = "relative_biomass_index",
    basis = "biomass", fleet = NA, survey = label, year = yr, year_basis = "calendar_year",
    value = est, unit = "t", source_type = "official_table",
    source_reference = paste(ref, "Table 6", trip, label), transformation = NA,
    notes = "Relative swept-area biomass. Do not sum the size groups with total biomass.")
  precision <- d
  precision$measure <- "biomass_index_cv"
  precision$basis <- "relative_scale"
  precision$value <- cv / 100
  precision$unit <- "ratio"
  precision$transformation <- "CV percent divided by 100."
  rbind(d, precision)
}
indices <- rbind(
  survey(1, "ECSI winter total", 582:596, 1),
  survey(1, "ECSI winter pre-recruits", 582:596, 3),
  survey(1, "ECSI winter recruited", 582:596, 5),
  survey(3, "WCSI Kaharoa total", 645:661, 1)
)

# Figure 5, p. 1786. The PDF embeds a tiled raster. Black primary series,
# fishing years ending 1990-2016 from left to right, not the offset red TCER.
# At 236 dpi x = 652 + 30.57 * (year - 1990). Pixel rows are measured
# from the top of p. 474 in the PDF. Ticks at y = 1915 (0) and 1560 (1).
point <- c(1561,1545.5,1516,1471,1511,1564,1599.5,1547,1572,1569.5,1588,1609,
           1570,1584,1565.5,1594.5,1573.5,1527.5,1507,1520,1528,1574,1585,1569,1573,1611.5,1581)
top <- c(1528,1511,1478,1429,1475,1533,1570,1512,1531,1536,1557,1580,1536,1550,
         1533,1564,1540,1489,1464,1477,1490,1538,1551,1532,1536,1576,1541)
bottom <- c(1590,1574,1545,1504,1539,1592,1622,1575,1607,1597,1613,1631,1597,1610,
            1592,1620,1600,1558,1541,1555,1559,1603,1613,NA,1603,1641,1613)
cpue <- function(y) round((1915 - y) / 355, 2)
index5 <- data.frame(assessment_id = id[2], type = "index", measure = "relative_biomass_index",
  basis = "index_scale", fleet = NA, survey = "STA 5 standardised target CPUE",
  year = 1990:2016, year_basis = "model_year", value = cpue(point), unit = "relative CPUE",
  source_type = "digitized", source_reference = paste(ref, "Figure 5 p. 1786 primary series"),
  transformation = "Black point centres read on linear axis to approximately 0.01 index units.",
  notes = "Status indicator based on positive target catch. Not unstandardised catch and effort.")
inputs <- rbind(catches, indices, index5)
inputs$season <- ifelse(startsWith(inputs$survey, "ECSI"), "winter", NA)
inputs$observation_id <- paste(inputs$assessment_id, ifelse(is.na(inputs$survey), "landings",
                              inputs$survey), inputs$year, sep = ":")
for (field in c("age", "sex", "region", "sampling_time", "length_bin", "length_bin_lower",
                "length_bin_upper", "sample_size", "age_error", "partition", "weight_bin")) {
  inputs[[field]] <- NA
}
# The observed indices are also the official stock status time series.
indicator <- subset(inputs, measure == "relative_biomass_index" &
                    survey %in% c("ECSI winter recruited", index5$survey[1], "WCSI Kaharoa total"))
outputs <- data.frame(assessment_id = indicator$assessment_id, type = "index",
  measure = ifelse(indicator$assessment_id == id[2], "standardised_cpue_index", "survey_biomass_index"),
  fleet = NA, survey = indicator$survey, sex = NA, region = NA, season = indicator$season,
  year = indicator$year, age = NA, age_group = NA, value = indicator$value, se = NA,
  lwr = NA_real_, upr = NA_real_, unit = indicator$unit, source_type = indicator$source_type,
  source_reference = paste(indicator$source_reference, "and section 5"),
  notes = "Same series as the assessment index. Not absolute population biomass or SSB.", scenario = NA)
j <- outputs$assessment_id == id[2]
outputs$lwr[j] <- cpue(bottom)
outputs$upr[j] <- cpue(top)
outputs$notes[j] <- "Digitized primary index and 95% confidence limits. Approximate to 0.01. Lower limit unclear in 2013."
targets <- data.frame(assessment_id = id, type = "management",
  measure = c("survey_biomass_target", "CPUE_ratio_to_target", "survey_biomass_target"),
  fleet = NA, survey = c("ECSI winter recruited", index5$survey[1], "WCSI Kaharoa total"),
  sex = NA, region = NA, season = NA, year = c(NA, 2016, NA), age = NA, age_group = NA,
  value = c(577, 0.94, 1766), se = NA, lwr = NA, upr = NA, unit = c("t", "ratio", "t"),
  source_type = "official_document",
  source_reference = paste(ref, "section 5 pp.", c(1789, 1791, 1793)),
  notes = c("1991-2016 geometric mean proxy.", "2015-16 index reported at 94% of target.",
            "Printed 2005-2017 geometric mean. Table 6 yields 1762.65 t. Keep the official target."),
  scenario = c("1991-2016 recruited biomass reference", NA, "2005-2017 total biomass reference"))
outputs <- rbind(outputs, targets)
tables <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
               inputs = inputs, outputs = outputs)
paths <- file.path("database", paste0(names(tables), ".csv"))
for (i in seq_along(paths)) {
  fields <- names(read.csv(text = readLines(paths[i], n = 1L)))
  stopifnot(setequal(fields, names(tables[[i]])))
  tables[[i]] <- tables[[i]][fields]
}
if ("--write" %in% commandArgs(TRUE)) {
  source("data-raw/scripts/shared/candidate_register_io.R")
  path <- "database/candidates.csv"
  register <- read.csv(path, na.strings = c("", "NA"))
  rows <- match(stock, register$candidate_unit_id)
  stopifnot(!anyNA(rows), all(register$import_status[rows] == "not_started"),
            !any(stock %in% read.csv(paths[1])$stock_id),
            !any(id %in% read.csv(paths[2])$assessment_id))
  for (i in seq_along(paths)) {
    write.table(tables[[i]], paths[i], append = TRUE, sep = ",", na = "",
                qmethod = "double", row.names = FALSE, col.names = FALSE)
  }
  for (i in seq_along(rows)) {
    d <- register[rows[i], ]
    d$match_status <- "matched"
    d$matched_stock_id <- stock[i]
    d$import_status <- "partial"
    replace_candidate_register_row(path, rows[i], d, d$candidate_id)
  }
}

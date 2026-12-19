# Rscript data-raw/tests/test_audit_ss_settings.R
# Check one documented setting per stock against cached reports or native SS3 headers.
a <- read.csv("database/assumptions.csv", colClasses = "character")
stocks <- read.csv("database/assessments.csv", colClasses = "character")
folder <- function(id, shared = FALSE) {
  stock <- stocks$stock_id[match(id, stocks$assessment_id)]
  file.path("source_cache", stock, if (shared) "supporting_sources" else id)
}
check <- function(id, key, expected) {
  value <- a$value[a$assessment_id == id & a$setting == key]
  if (!identical(value, expected)) stop(id, " ", key, " should be ", expected)
}
report <- function(id, file, evidence, key, expected, shared = FALSE) {
  path <- file.path(folder(id, shared), file)
  text <- if (grepl("pdf$", file)) pdftools::pdf_text(path) else readLines(path, warn = FALSE)
  text <- gsub("[[:space:]]+", " ", paste(text, collapse = " "))
  stopifnot(all(vapply(evidence, grepl, logical(1), x = text, fixed = TRUE)))
  check(id, key, expected)
}
report("ices_cod_irish_sea_2026", "WGCSE_2026_Cod_7a.pdf",
       "Year 0 1 2 3 4 5 6+", "ages", "0-6+")
report("ices_herring_central_baltic_2026", "wgbfas_2026_herring_section.pdf",
       "Year Age 0 Age 1 Age 2 Age 3 Age 4 Age 5 Age 6 Age 7 Age 8+", "model_ages", "0-8+", TRUE)
report("ices_horse_mackerel_9a_2024", "WGHANSA_2024v2.txt",
       c("one area, annual, age-based model", "age 11 representing a plus group) with sexes combined"),
       "model_structure", "Annual one-area model, sexes combined; ages 0-10 and 11+; 1992-2023.", TRUE)
report("ices_sole_north_sea_2025", "wgnssk_2025_sole_4.txt",
       "(SSB) is calculated at the start of the year", "spawning_stock_biomass_timing", "Start of year")
report("ices_anchovy_gulf_cadiz_2025", "WGHANSA_2025.txt",
       "Spawning time 1st april", "spawning_time", "1 April, fraction 0.25 of the calendar year")
report("noaa_goa_rex_sole_2026", "goa_rex_assessment_2026.pdf",
       "Male and female natural mortality were fixed and equal to 0.17",
       "natural_mortality", "0.17 per year, fixed for both sexes")
report("iphc_pacific_halibut_2025", "IPHC-2026-SA-01.pdf",
       "Each of the four models in the ensemble was equally weighted", "assessment_ensemble",
       "Four equally weighted models: Coastwide long, AAF long, Coastwide short, AAF short", TRUE)
# DFO 2022/010 Appendix E.4.1 uses the legacy cache directory.
ym <- readLines("source_cache/dfo_yellowmouth/source_material/report.txt", warn = FALSE)
stopifnot(any(grepl("from 1 to the accumulator age class of 60", ym, fixed = TRUE)))
check("dfo_yellowmouth_2021", "model_age_range", "1-60; age 60 is the accumulator")
for (id in c("ices_herring_gulf_bothnia_2026", "ices_seabass_8ab_2026")) {
  bothnia <- id == "ices_herring_gulf_bothnia_2026"
  file <- if (bothnia) "ICES_SAG_2026_key_22377.xml" else "ICES_StockAssessment_22538.xml"
  doc <- xml2::read_xml(file.path(folder(id), file))
  ages <- xml2::xml_text(xml2::xml_find_first(doc, "//Fage"))
  if (bothnia) check(id, "Fbar_ages", paste0(ages, "; unweighted arithmetic mean"))
  else check(id, "Fbar_age_range", ages)
}

# SS3's -1 sex code is a single-sex model. The magnitude is the sex count.
native <- function(id, filename, dimensions, label, key = "dimensions") {
  path <- list.files(folder(id), recursive = TRUE, full.names = TRUE)
  file <- path[basename(path) == filename]
  stopifnot(length(file) == 1)
  header <- readLines(file, n = 45, warn = FALSE)
  number <- function(tag) {
    row <- grep(paste0("#_", tag), header, value = TRUE, ignore.case = TRUE)
    stopifnot(length(row) == 1)
    scan(text = row, comment.char = "#", quiet = TRUE)
  }
  observed <- c(number("N_?areas"), number("Nseas"), abs(number("N(sex|gender)")), number("Nages"))
  stopifnot(identical(observed, dimensions))
  check(id, key, label)
}
native("noaa_black_rockfish_oregon_2023", "datafile.dat", c(1,1,2,40),
       "1 area; 1 season; 12 months per season; 2 sexes; ages 0-40")
native("noaa_west_coast_yelloweye_2025", "yelloweye_data.ss", c(2,1,1,100),
       "2 areas; 1 sex; 1 season; model ages 0-100")
native("noaa_canary_rockfish_2023", "data.ss", c(1,1,2,40),
       "One coastwide area; two sexes; one annual season; Report.sso columns age 0-40")
native("noaa_pacific_coast_dover_sole_2021", "2021_dover.dat", c(1,1,2,60),
       "One area; two sexes; one annual season; 60 maximum age; report age surfaces 0-60")
native("noaa_chilipepper_2025", "Chili_2025.dat", c(1,1,2,35),
       "1875-2024 annual data; one U.S. Pacific Coast area; two sexes; ages 0-35+; Stock Synthesis 3.30.23.1",
       "model_dimensions")

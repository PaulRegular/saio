# Run from the SAIO root with the original files in source_cache.
source("data-raw/scripts/shared/read_curation_database.R")
source("data-raw/scripts/shared/audit_values.R")
ids <- c("ices_cod_iceland_2026", "jrn_redfish_beaked_2026", "asmfc_striped_bass_atlantic_2018")

read_runs <- function(ids) {
  read <- .saio_local_tables("database")$read
  tables <- c("inputs", "assumptions", "outputs")
  db <- lapply(setNames(tables, tables), read, ids = ids, id_column = "assessment_id")
  lapply(ids, function(id) lapply(db, function(z) subset(z, assessment_id == id)))
}
runs <- read_runs(ids)

# Read labelled cells directly from the MFRI data widgets. The two N totals
# intentionally cover different ages. Neither includes an extra plus group.
cod <- runs[[1]]
path <- file.path("source_cache/ck_ices_nwwg_morhua_ice5a", ids[1], "MFRI_COD_2026_tables.html")
html <- xml2::read_html(path)
labels <- xml2::xml_text(xml2::xml_find_all(html, "//h3"))
widgets <- xml2::xml_find_all(html, "//script[@type='application/json']")
mfri <- function(title) {
  d <- jsonlite::fromJSON(xml2::xml_text(widgets[[match(title, labels)]]))$x
  col <- xml2::xml_text(xml2::xml_find_all(xml2::read_html(d$container), "//th"))
  mat <- t(d$data)
  dimnames(mat) <- list(mat[, 1], col)
  mat <- mat[, -c(1:3), drop = FALSE]
  mat[] <- gsub(",", "", mat, fixed = TRUE)
  suppressWarnings(storage.mode(mat) <- "numeric")
  mat
}
compare <- function(x, mat) {
  k <- cbind(match(x$year, rownames(mat)), match(x$age, colnames(mat)))
  stopifnot(!anyNA(k), !anyDuplicated(as.data.frame(k)),
            sum(is.finite(mat)) == nrow(x), all(x$value == mat[k]))
}
i <- cod$inputs
compare(subset(i, type == "catch"), mfri("Catch at age"))
compare(subset(i, type == "catch_weight"), mfri("Catch-weights"))
compare(subset(i, measure == "spawning_weight_at_age"), mfri("SSB-weights"))
compare(subset(i, type == "weight" & measure == "weight_at_age"), mfri("Stock-weights"))
compare(subset(i, type == "maturity"), mfri("Maturity at age"))
for (survey_name in c("IS-SMB", "IS-SMH")) {
  compare(subset(i, survey == survey_name), mfri(paste(survey_name, "index")))
}
N <- mfri("Stock in numbers")
compare(subset(cod$outputs, measure == "numbers_at_age"), N)
compare(subset(cod$outputs, measure == "fishing_mortality_at_age"), mfri("Fishing mortality"))
for (name in c("total_numbers", "total_numbers_all_ages")) {
  z <- subset(cod$outputs, measure == name)
  ages <- if (name == "total_numbers") 3:14 else 1:14
  stopifnot(nrow(z) == 72, all(z$value == rowSums(N[as.character(z$year), ages])))
}
ssb <- subset(cod$outputs, measure == "SSB")
m <- mfri("Assessment summary")[as.character(ssb$year), ]
stopifnot(all(ssb$value == m[, "SSB"]), all(ssb$lwr == m[, "Low SSB"]),
          all(ssb$upr == m[, "High SSB"]), all(i$value[i$type == "M"] == .2),
          any(cod$assumptions$value == "MUPPET"))

# Read the JRN-AFWG year labels in the two different column positions.
red <- runs[[2]]
doc <- rvest::read_html(file.path("source_cache/ck_ices_afwg_mentella_deep_1_2",
                                  ids[2], "JRN-AFWG_2026.html"))
series <- function(table, year, columns, ages) {
  path <- sprintf("//table[caption[starts-with(normalize-space(.),'Table %s.')]]", table)
  d <- rvest::html_table(rvest::html_element(doc, xpath = path), header = FALSE, convert = FALSE)
  m <- as.matrix(d[-1, columns])
  m[] <- gsub("[[:space:]\u00a0\u202f]", "", m, perl = TRUE)
  suppressWarnings(storage.mode(m) <- "numeric")
  dimnames(m) <- list(substr(d[[year]][-1], 1, 4), ages)
  stopifnot(identical(rownames(m), as.character(1992:2025)))
  m
}
catch <- subset(red$inputs, fleet == "All fisheries (source total)" & measure == "numbers_at_age")
n <- subset(red$outputs, measure == "numbers_at_age")
stopifnot(!nrow(audit_age_matrix(catch, series("6.8", 1, 2:15, 6:19))),
          !nrow(audit_age_matrix(n, series("6.20a", 3, 4:21, 2:19))))
z <- subset(red$outputs, measure == "SSB")
stopifnot(nrow(z) == 34, all(z$value == series("6.21", 1, 5, "SSB")[as.character(z$year), 1]),
          all(subset(red$inputs, type == "M")$value == .05),
          any(red$assumptions$value == "Fixed 0.05 per year"))

# The 2017 DE 30 Trawl row already exceeds one in the printed SAW report.
bass <- runs[[3]]
path <- "source_cache/ck_nefsc_garmiii_saxatilis_gom_chatt/supporting_sources/SAW66_2018_framework.pdf"
pages <- strsplit(suppressMessages(pdftools::pdf_text(path)), "\n")
lines <- trimws(unlist(pages[662:665]))
de <- grep("^DE *30 *Trawl", lines)[1]
last <- grep("^2017 +", lines[de:length(lines)], value = TRUE)[1]
prop <- scan(text = last, quiet = TRUE)[-1]
z <- subset(bass$inputs, survey == "DE 30 Trawl" & measure == "proportion_at_age" & year == 2017)
stopifnot(identical(as.integer(z$age), which(prop >= 0)),
          all(z$value == prop[z$age]), abs(sum(z$value) - 1.105) < 1e-7)
annual <- function(page) {
  rows <- grep("^(19|20)[0-9]{2} +", trimws(pages[[page]]), value = TRUE)
  m <- as.matrix(read.table(text = gsub(",", "", rows), row.names = 1))
  stopifnot(identical(rownames(m), as.character(1982:2017)))
  colnames(m)[1:15] <- 1:15
  m
}
by_page <- c(catch_weight_at_age = 649, spawning_weight_at_age = 650, weight_at_age = 651,
             fishing_mortality_at_age = 1111, numbers_at_age = 1114, mature_biomass_at_age = 1115)
for (measure_name in names(by_page)) {
  key <- by_page[[measure_name]]
  rows <- if (key < 1000) bass$inputs else bass$outputs
  stopifnot(!nrow(audit_age_matrix(subset(rows, measure == measure_name), annual(key)[, 1:15])))
}
z <- subset(bass$outputs, measure == "SSB")
ssb <- annual(1115)[as.character(z$year), ]
stopifnot(all(z$value == ssb[, 16]), all(z$se == ssb[, 17]),
          any(grepl("Curve Fit", bass$assumptions$value)))
message("MFRI, JRN-AFWG and SAW age tables checked.")

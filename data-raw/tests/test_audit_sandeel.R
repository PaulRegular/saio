# Run from the SAIO root with the original files in source_cache.
source("data-raw/scripts/shared/read_curation_database.R")
source("data-raw/scripts/shared/audit_values.R")
ids <- c("ices_sandeel_area_1r_2026", "ices_sandeel_area_2r_2026",
         "ices_sandeel_area_3r_2026", "ices_sandeel_area_4_2025")

read_runs <- function(ids) {
  read <- .saio_local_tables("database")$read
  tables <- c("inputs", "assumptions", "outputs")
  db <- lapply(setNames(tables, tables), read, ids = ids, id_column = "assessment_id")
  lapply(ids, function(id) lapply(db, function(z) subset(z, assessment_id == id)))
}
runs <- read_runs(ids)

root <- "source_cache/ck_ices_hawg_dubius_ns/supporting_sources"
folders <- c(file.path("source_cache/ices_sandeel_area_1r", ids[1]),
             file.path(root, c("2026_san.sa.2r", "2026_san.sa.3r", "2025_san.sa.4")))
report <- function(j, year) {
  path <- file.path(folders[j], paste0("HAWG_", year, ".pdf"))
  strsplit(suppressMessages(pdftools::pdf_text(path)), "\n", fixed = TRUE)
}
hawg <- report(1, 2026)
for (j in seq_along(ids)) {
  if (j == 4) hawg <- report(4, 2025)
  i <- runs[[j]]$inputs
  o <- runs[[j]]$outputs
  years <- sort(unique(o$year))
  stopifnot(length(years) == c(43, 43, 39, 32)[j],
            any(grepl("half-year", runs[[j]]$assumptions$value)))
  # Read each printed year independently and select columns by season and age.
  compare <- function(rows, pages, columns) {
    lines <- trimws(unlist(hawg[pages]))
    if (max(columns) == 10) {
      lines <- lines[lengths(strsplit(lines, "[[:space:]]+")) == 11]
    }
    for (yr in years) {
      z <- rows[rows$year == yr, ]
      source <- grep(paste0("^", yr, "[[:space:]]"), lines, value = TRUE)
      if (length(source) != 1) stop(paste(j, yr, pages[1], paste(source, collapse = "|")))
      x <- suppressWarnings(as.numeric(strsplit(source, "[[:space:]]+")[[1]][-1]))
      stopifnot(length(x) >= max(columns), nrow(z) == length(columns),
                !anyDuplicated(paste(z$age, z$season)))
      idx <- order(z$season, z$age)
      stopifnot(isTRUE(all.equal(z$value[idx], x[columns], tolerance = 1e-9)))
    }
  }
  p <- function(a, b, c, d) c(a, b, c, d)[j] + 0:1
  compare(subset(i, type == "catch" & !is.na(age)),
          c(p(513, 533, 553, 618), if (j <= 2) c(515, 535)[j]), 1:10)
  for (type_name in c("weight", "catch_weight")) {
    compare(subset(i, type == type_name), p(516, 536, 555, 620), 1:9)
  }
  compare(subset(i, type == "maturity"), p(518, 538, 557, 622), 1:9)
  compare(subset(i, type == "M"), p(527, 546, 565, 630), 1:9)
  compare(subset(o, measure == "numbers_at_age"), p(529, 548, 567, 632), c(2:5, 1))
  compare(subset(o, measure == "fishing_mortality_at_age" & season == "annual"),
          p(523, 542, 561, 626), 1:5)
  compare(subset(o, measure == "Fbar"), p(523, 542, 561, 626), 6)
  compare(subset(o, measure == "SSB"), p(531, 550, 569, 634), 3)

  # Match the independently published, rounded SAG limits to the precise Fbar.
  key <- c(21280, 21281, 21282, 19335)[j]
  tables <- rvest::html_table(rvest::read_html(file.path(folders[j], paste0("SAG_", key, ".html"))))
  sag <- Filter(function(x) all(c("Low F", "High F", "Year") %in% names(x)), tables)[[1]]
  f <- subset(o, measure == "Fbar")
  k <- match(f$year, sag$Year)
  stopifnot(!anyNA(k), all(f$lwr == as.numeric(sag[["Low F"]][k])),
            all(f$upr == as.numeric(sag[["High F"]][k])),
            all(f$value >= f$lwr - .005 & f$value <= f$upr + .005))
}
message("Sandeel seasonal series and annual results verified for four areas.")

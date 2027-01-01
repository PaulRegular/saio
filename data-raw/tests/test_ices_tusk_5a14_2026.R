root <- '.'
register <- read.csv(file.path(root, 'database/candidates.csv'), stringsAsFactors = FALSE,
  na.strings = c('', 'NA'), check.names = FALSE)
stocks <- read.csv(file.path(root, 'database', 'stocks.csv'), stringsAsFactors = FALSE)
assessments <- read.csv(file.path(root, 'database', 'assessments.csv'), stringsAsFactors = FALSE)
candidate_id <- 'ICES:usk.27.5a14'
unit_id <- 'ices_tusk_5a14'
assessment_id <- paste0(unit_id, '_2026')
row <- match(candidate_id, register$candidate_id)
stopifnot(!is.na(row))
screened <- register[row, , drop = FALSE]
stopifnot(
  screened$official_stock_id == 'usk.27.5a14',
  screened$scientific_name == 'Brosme brosme',
  screened$inventory_assessment_year == 2026L,
  screened$candidate_unit_id == unit_id,
  screened$match_status == 'matched',
  screened$screening_status == 'screened',
  screened$eligibility == 'eligible',
  screened$import_status == 'partial',
  screened$matched_stock_id == unit_id,
  grepl('SAM', screened$catch_age_evidence, fixed = TRUE),
  grepl('Subarea 14 total landed tonnes', screened$catch_age_evidence, fixed = TRUE),
  grepl('G3239', screened$survey_age_evidence, fixed = TRUE),
  grepl('autumn survey maturity', screened$maturity_evidence, fixed = TRUE),
  grepl('0.15 per year', screened$mortality_evidence, fixed = TRUE),
  grepl('Fbar ages 7-10', screened$output_evidence, fixed = TRUE),
  grepl('English 2026 report', screened$decision_reason, fixed = TRUE),
  grepl('separate roles', screened$decision_reason, fixed = TRUE),
  any(stocks$stock_id == unit_id),
  any(assessments$assessment_id == assessment_id),
  all(assessments$inputs_status[assessments$assessment_id == assessment_id] == 'partial'),
  all(assessments$outputs_status[assessments$assessment_id == assessment_id] == 'partial')
)

read_assessment_rows <- function(path, id) {
  rg <- Sys.which('rg')
  stopifnot(nzchar(rg))
  found <- suppressWarnings(system2(rg, c('--color', 'never', '--no-heading',
    '--no-line-number', '-F', id, path), stdout = TRUE, stderr = FALSE))
  status <- attr(found, 'status')
  if (is.null(status)) status <- 0L
  stopifnot(status %in% c(0L, 1L))
  found <- found[startsWith(found, paste0('"', id, '",'))]
  if (!length(found)) return(data.frame())
  header <- readLines(path, n = 1L, warn = FALSE)
  read.csv(text = paste(c(header, found), collapse = '\n'),
    stringsAsFactors = FALSE, na.strings = c('', 'NA'), check.names = FALSE)
}

inputs <- read_assessment_rows(file.path(root, 'database', 'inputs.csv'), assessment_id)
outputs <- read_assessment_rows(file.path(root, 'database', 'outputs.csv'), assessment_id)
stopifnot(nrow(inputs) == 461L, nrow(outputs) == 191L)
historical <- outputs[is.na(outputs$scenario) & outputs$year <= 2025L, , drop = FALSE]
forecast <- outputs[!is.na(outputs$scenario) & outputs$scenario == 'forecast', , drop = FALSE]
stopifnot(
  identical(sort(unique(historical$year)), 1979:2025),
  identical(sort(unique(forecast$year)), 2026L),
  nrow(historical) == 188L, nrow(forecast) == 3L,
  setequal(unique(historical$measure), c('recruitment', 'total_biomass', 'SSB', 'Fbar')),
  setequal(unique(forecast$measure), c('recruitment', 'total_biomass', 'SSB')),
  all(historical$source_type == 'official_table'),
  all(forecast$source_type == 'official_table'),
  all(is.na(outputs$se)),
  all(is.finite(outputs$lwr)), all(is.finite(outputs$upr)),
  all(outputs$lwr <= outputs$value & outputs$value <= outputs$upr),
  historical$value[historical$year == 1979L & historical$measure == 'SSB'] == 16244,
  historical$value[historical$year == 2025L & historical$measure == 'Fbar'] == 0.107,
  forecast$value[forecast$measure == 'SSB'] == 13829,
  all(is.finite(inputs$value))
)

cache_options <- c(file.path(root, 'source_cache/ices_tusk_5a14/ices_tusk_5a14_2026'),
  file.path(root, 'source_cache/ices_tusk_5a14/ices_tusk_5a14_2026'))
cache <- cache_options[dir.exists(cache_options)][1L]
manifest <- read.csv(file.path(root, 'data-raw/provenance', assessment_id, 'sources.csv'),
  stringsAsFactors = FALSE)
files <- c('MFRI_tusk_2026_technical_report.html', 'MFRI_tusk_2026_advice.html',
  'MFRI_tusk_2023_technical_report.pdf', 'ICES_WKICEMP_2022_benchmark.pdf',
  'ICES_stock_graphs_2026_key_22530.html', 'ICES_source_data_2026_key_22530.html',
  'ICES_advice_2026_record_7219.html', 'ICES_stock_annex_2023_metadata.json')
stopifnot(nrow(manifest) == length(files) + 7L, !anyDuplicated(manifest$file),
  all(files %in% manifest$file), all(file.exists(file.path(cache, files))),
  all(file.info(file.path(cache, files))$size == manifest$bytes[match(files, manifest$file)]),
  all(manifest$retrieved_on[match(files, manifest$file)] == '2026-10-30'),
  all(nchar(manifest$sha256[match(files, manifest$file)]) == 64L))

adv <- file.path(cache, "ICES_advice_2026_30932444.pdf")
a <- pdftools::pdf_text(adv)
p <- pdftools::pdf_data(adv)
stopifnot(grepl("0.15 for all ages in all years", a[3], fixed = TRUE),
  grepl("catch-at-age data and survey data from Division 5.a", a[2], fixed = TRUE),
  grepl("95% confidence intervals", a[7], fixed = TRUE),
  grepl("2 562", a[4], fixed = TRUE))
# Independent check from PDF word positions in the rightmost column.
area_totals <- function(page) {
  d <- p[[page]]
  year <- as.integer(sub("[*]+$", "", d$text[d$x < 100 & grepl("^[12][0-9]{3}[*]*$", d$text)]))
  y <- d$y[d$x < 100 & grepl("^[12][0-9]{3}[*]*$", d$text)]
  pos <- match(1979:2025, year)
  stopifnot(!anyNA(pos))
  vapply(y[pos], function(u) {
    vals <- d[d$x > 514 & abs(d$y - u) <= 1, ]
    as.numeric(paste0(vals$text[order(vals$x)], collapse = ""))
  }, numeric(1L))
}
ice <- area_totals(5L)
grn <- area_totals(6L)
region <- inputs[inputs$measure == "landings_biomass", ]
check_area <- function(area, expected) {
  x <- region[region$region == area, ]
  x <- x[order(x$year), ]
  stopifnot(identical(x$year, 1979:2025), all(x$value == expected),
    all(x$unit == "tonnes"), all(is.na(x$age)),
    grepl("Preliminary", x$notes[47], fixed = TRUE))
}
check_area("ICES Division 5.a", ice)
check_area("ICES Subarea 14", grn)
m <- inputs[inputs$measure == "natural_mortality_at_age", ]
stopifnot(nrow(m) == 10L, all(m$value == 0.15), all(is.na(m$year)),
  identical(sort(m$age), 1:10), all(m$type == "M"), all(m$basis == "per_year"))
# Table 10 and the SAG chart legend round F, unlike the SAG source table.
# The chart legend identifies the two tails explicitly.
z <- trimws(strsplit(a[7], "\n")[[1L]])
summary_rows <- grep("^[12][0-9]{3} +", z, value = TRUE)
summary_table <- read.table(text = summary_rows[1:47])
stopifnot(identical(summary_table$V1, 1979:2025))
g <- xml2::read_html(file.path(cache, "ICES_stock_graphs_2026_key_22530.html"))
rows <- xml2::xml_find_all(g, "//*[@id='ctl11_tblLegend']//tr")
cell <- function(x) xml2::xml_text(xml2::xml_find_all(x, "./td|./th"))[1:11]
stopifnot(identical(cell(rows[[1L]])[9:11], c("Fishing Pressure", "97.5%", "2.5%")))
legend_data <- suppressWarnings(t(vapply(rows[4:51], function(x)
  as.numeric(cell(x)), numeric(11L))))
stopifnot(identical(as.integer(legend_data[, 1]), 1979:2026),
  all(legend_data[1:47, 8] == summary_table$V8))
delta <- summary_table$V8 - ice - grn
stopifnot(sum(delta == 0) == 34L, sum(abs(delta) == 1) == 8L,
  all(delta[abs(delta) > 1] == c(52, 58, 67, 12, 457)),
  identical((1979:2025)[delta == grn], 2025L))
for (measure in c("recruitment", "SSB", "Fbar")) {
  v <- outputs[outputs$measure == measure, ]
  v <- v[order(v$year), ]
  cols <- switch(measure, recruitment = c(4, 2, 3), SSB = c(7, 5, 6), Fbar = c(11, 9, 10))
  pdf_cols <- switch(measure, recruitment = 2:4, SSB = 5:7, Fbar = 9:11)
  triples <- as.matrix(v[c("lwr", "value", "upr")])
  expected <- legend_data[seq_len(nrow(v)), cols]
  chart_tol <- if (measure == "Fbar") ifelse(triples >= 0.2, 0.0050001, 0) else 0
  stopifnot(all(abs(triples - expected) <= chart_tol),
    all(grepl("95% confidence intervals", v$notes, fixed = TRUE)),
    all(abs(triples[1:47, ] - as.matrix(summary_table[pdf_cols])) <=
      if (measure == "Fbar") 0.0050001 else 0))
}
stopifnot(all(grepl("coverage", outputs$notes[outputs$measure == "total_biomass"])),
  !any(grepl("95%", outputs$notes[outputs$measure == "total_biomass"])))
# Read the chart independently at the first year, peaks and intermediate
# and terminal ticks. Values are approximate grams on the printed axes.
w <- inputs[inputs$measure == "weight_at_age", ]
stopifnot(nrow(w) == 357L, all(w$unit == "g"), all(w$source_type == "digitized"),
  all(w$region == "ICES Division 5.a"), all(w$basis == "g_per_fish"),
  identical(sort(unique(w$year)), 1985:2025), identical(sort(unique(w$age)), 2:10),
  !anyDuplicated(w[c("age", "year")]), all(w$value > 0))
anchor <- data.frame(
  age = c(2, 2, 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 10),
  year = c(1985, 2010, 2025, 1985, 2000, 2010, 1990, 2010, 2020, 2025, 1985, 2000, 2025),
  grams = c(35, 78, 49, 74, 175, 390, 348, 852, 1317, 1545, 2036, 2350, 3180),
  tolerance = c(1, 1, 1, 1, 2, 2, 3, 4, 5, 6, 9, 9, 9))
checked <- merge(anchor, w)
stopifnot(nrow(checked) == nrow(anchor), all(abs(checked$grams - checked$value) <= checked$tolerance))
gaps <- c("2/1991", "2/2000", "2/2018", "3/1998", "3/2000", "3/2025", "4/2001",
  "5/2018", "8/2004", "8/2025", "9/2011", "9/2015")
stopifnot(!any(paste(w$age, w$year, sep = "/") %in% gaps))
cat("Tusk regional landings, M, Figure 15 stock weights and reported intervals passed.\n")

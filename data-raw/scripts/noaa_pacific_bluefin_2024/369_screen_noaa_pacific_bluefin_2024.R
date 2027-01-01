root <- "."
register_path <- file.path(root, 'database/candidates.csv')
cache_dir <- file.path(root, 'source_cache/noaa_pacific_bluefin_2024/source_material')

sha256_file <- function(path) {
  bytes <- readBin(path, "raw", file.size(path))
  toupper(digest::digest(bytes, serialize = FALSE, algo = "sha256"))
}

expected <- data.frame(
  file = c('isc_pacific_bluefin_2024_assessment.pdf', 'isc_pbfwg_data_prep_2024.pdf',
    'isc_stock_assessment_catalogue.html'),
  sha256 = c('8B3BBF6F3F9A1C469EA4FF59436E7BC018FAB523118442F3969E09C1123E7B46',
    '25E1639624DCB2746A24D6A0001EB7B172056F134D027CC7FF5C561B59DE04DE',
    '11BAD140D41C32CC41F01169D1CDA2DBC2712A5871C1909AB9E54ABE71A76C6E'),
  stringsAsFactors = FALSE
)
manifest <- read.csv(file.path(cache_dir, 'sources.csv'), stringsAsFactors = FALSE)
for (i in seq_len(nrow(expected))) {
  path <- file.path(cache_dir, expected$file[i])
  source_row <- match(expected$file[i], manifest$file)
  if (!file.exists(path) || is.na(source_row) ||
      toupper(manifest$sha256[source_row]) != expected$sha256[i] ||
      sha256_file(path) != expected$sha256[i]) {
    stop('A pinned Pacific bluefin source is missing or differs from its manifest: ',
      expected$file[i], call. = FALSE)
  }
}

catalogue <- paste(readLines(file.path(cache_dir, 'isc_stock_assessment_catalogue.html'),
  warn = FALSE, encoding = 'UTF-8'), collapse = ' ')
if (!grepl('Pacific Bluefin Tuna', catalogue, fixed = TRUE) ||
    !grepl('non-disclosure agreement', catalogue, fixed = TRUE)) {
  stop('The pinned ISC catalogue no longer verifies the PBF listing or data-file access terms.',
    call. = FALSE)
}

stocksmart_path <- file.path(root, 'source_cache', 'shared/noaa_stocksmart',
  'stock_assessment_summary.rda')
stocksmart_env <- new.env(parent = emptyenv())
load(stocksmart_path, envir = stocksmart_env)
stocksmart <- stocksmart_env$stock_assessment_summary
stocksmart <- stocksmart[as.character(stocksmart$stock_id) == '11687' &
  stocksmart$assessment_year == 2024, , drop = FALSE]
if (nrow(stocksmart) != 1L || stocksmart$assessment_id != 13484L ||
    stocksmart$last_data_year != 2023L || stocksmart$science_center != 'PIFSC' ||
    stocksmart$review_result != 'Full acceptance' || stocksmart$assessment_model != 'SS' ||
    abs(as.numeric(stocksmart$model_version) - 3.30) > 0.001) {
  stop('The pinned NOAA Stock SMART snapshot no longer verifies the 2024 Pacific bluefin run.',
    call. = FALSE)
}

register <- read.csv(register_path, stringsAsFactors = FALSE, na.strings = c('', 'NA'))
stocks <- read.csv(file.path(root, 'database', 'stocks.csv'), stringsAsFactors = FALSE,
  na.strings = c('', 'NA'))
assessments <- read.csv(file.path(root, 'database', 'assessments.csv'), stringsAsFactors = FALSE,
  na.strings = c('', 'NA'))

# The stock-specific importer now owns the assessment. A re-screen must leave it intact.
unit_id <- "noaa_isc_pacific_bluefin"
row <- register[register$candidate_id %in% "NOAA:11687", ]
stopifnot(nrow(row) == 1L, row$scientific_name == "Thunnus orientalis",
          row$inventory_assessment_year == 2024L, row$candidate_unit_id == unit_id,
          row$eligibility == "eligible", row$screening_status == "screened",
          sum(register$candidate_unit_id %in% unit_id) == 1L)
if (row$match_status == "matched") {
  stopifnot(row$matched_stock_id == unit_id, row$import_status == "partial",
            sum(stocks$scientific_name %in% "Thunnus orientalis") == 1L,
            "noaa_isc_pacific_bluefin_2024" %in% assessments$assessment_id)
}

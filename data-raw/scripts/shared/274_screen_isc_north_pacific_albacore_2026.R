path <- file.path('database/candidates.csv')
x <- read.csv(path, stringsAsFactors = FALSE, na.strings = c('', 'NA'))
ids <- c('NOAA:11682', 'DFO:Pacific:Albacore Tuna - North Pacific')
i <- match(ids, x$candidate_id)
if (anyNA(i) || anyDuplicated(x$candidate_id[i])) {
  stop('Expected one NOAA and one DFO North Pacific albacore inventory row.', call. = FALSE)
}

# Retain the inventory years. The joint ISC report supersedes the older listings.
unit <- "north_pacific_albacore"
stopifnot(all(x$candidate_unit_id[i] == unit),
          all(x$eligibility[i] == "eligible"),
          all(x$screening_status[i] == "screened"),
          all(grepl("ISC26_ANNEX_08", x$detailed_source_url[i], fixed = TRUE)))
if (any(x$match_status[i] == "matched")) {
  events <- read.csv("database/assessments.csv")
  stopifnot(all(x$matched_stock_id[i] == unit), all(x$import_status[i] == "partial"),
            sum(events$assessment_id %in% "north_pacific_albacore_2026") == 1L)
}

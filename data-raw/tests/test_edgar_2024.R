crosswalk <- read.csv("data-raw/source_reviews/shared/edgar_2024.csv", fileEncoding = "UTF-8")
units <- read.csv("database/candidates.csv", fileEncoding = "UTF-8")$candidate_unit_id
stocks <- read.csv("database/stocks.csv", fileEncoding = "UTF-8")$stock_id
ids <- function(x) unlist(strsplit(x[nzchar(x)], "|", fixed = TRUE))
linked <- crosswalk$screen %in% c("assessment", "boundary_check", "candidate")
stopifnot(
  nrow(crosswalk) == 230L, !anyDuplicated(crosswalk$study_stock),
  all(ids(crosswalk$stock_id) %in% stocks),
  all(ids(crosswalk$candidate_unit_id) %in% units),
  all(linked == (nzchar(crosswalk$stock_id) | nzchar(crosswalk$candidate_unit_id))),
  sum(crosswalk$screen == "no_clear_link") == 29L,
  sum(crosswalk$screen == "outside_finfish") == 19L,
  sum(crosswalk$stock_id == "ices_herring_gulf_bothnia") == 2L,
  crosswalk$candidate_unit_id[crosswalk$study_stock == "Mackerel ICES Northeast Atlantic"] == "ices_mac_27_nea"
)
archive <- "source_cache/shared/edgar_2024/edgar.zip"
if (file.exists(archive)) {
  m <- read.csv("data-raw/provenance/shared/edgar_2024/sources.csv")
  stopifnot(digest::digest(file = archive, algo = "sha256") == m$sha256)
  path <- grep("/stocknames.csv$", unzip(archive, list = TRUE)$Name, value = TRUE)
  original <- read.csv(unz(archive, path))
  stopifnot(identical(crosswalk$study_stock, original$x))
}

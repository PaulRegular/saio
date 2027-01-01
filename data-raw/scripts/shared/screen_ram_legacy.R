# Compare the study's inventory to the reviewed crosswalk and screen the broader
# RAM release. Run at the repository root with the four verified source files.
read_ram <- function(version) {
  name <- paste0("RAMLDB-", version, ".zip")
  member <- paste0(if (version == "v4.66") "RAMLDB v4.66/" else "",
                   "R Data/DBdata[asmt][", version, "].RData")
  f <- gzcon(unz(file.path("source_cache/shared/ram_legacy", name), member, open = "rb"))
  on.exit(close(f))
  db <- new.env(parent = emptyenv())
  load(f, envir = db)
  db
}

study_stocks <- function(db) {
  # Pélissié et al., 02_classification.R. Apply the continuity check before
  # the 1950 cutoff. Neither the length nor the exclusion rule applies to SAIO.
  series <- db$timeseries_values_views
  duration <- function(x) {
    production <- c(x$TBbest[-1], NA) - x$TBbest + x$TCbest
    years <- x$year[!is.na(production)]
    if (!length(years) || diff(range(years)) + 1L > length(years)) return(0L)
    sum(years >= 1950)
  }
  n <- vapply(split(series, series$stockid), duration, integer(1))
  excluded <- c("ALBASATL", "BIGEYEATL", "BLTILESATLC", "DVANGSASC", "DVANGSAWC",
                "KINGKLIPSASC", "KINGKLIPSAWC", "PATCODARGS", "REDFISHSPP3LN",
                "SPURDNEATL", "SWORDSATL", "YELL3LNO", "YFINATL", "YNOSESKASCH")
  taxa <- db$taxonomy
  meta <- db$metadata
  fish <- taxa$phylum[match(meta$scientificname, taxa$scientificname)] == "Chordata"
  ids <- meta$stockid[which(fish & n[as.character(meta$stockid)] >= 25L)]
  setdiff(as.character(ids), excluded)
}

screen_ram <- function(db, paper) {
  meta <- db$metadata
  taxa <- db$taxonomy
  src <- db$timeseries_assessments_views
  src <- src[match(meta$stockid, src$stockid), ]
  stocks <- read.csv("database/stocks.csv", colClasses = "character")
  assessments <- read.csv("database/assessments.csv", colClasses = "character")
  candidates <- read.csv("database/candidates.csv", colClasses = "character")
  assessed <- stocks$stock_id %in% assessments$stock_id
  norm <- function(x) tolower(trimws(as.character(x)))
  match_names <- function(scientific, ids) {
    by_name <- split(ids, norm(scientific))
    vapply(norm(meta$scientificname), function(name) {
      if (is.na(name) || !nzchar(name)) return("")
      paste(unique(by_name[[name]]), collapse = " | ")
    }, character(1), USE.NAMES = FALSE)
  }
  data.frame(
    ram_stock_id = meta$stockid, name = meta$stocklong, region = meta$region,
    assessor = meta$assessorfull, scientific_name = meta$scientificname,
    phylum = taxa$phylum[match(meta$scientificname, taxa$scientificname)],
    in_study = meta$stockid %in% paper, ram_biomass_source = src$TBbest,
    ram_catch_source = src$TCbest, ram_survey_source = src$survB,
    same_name_assessed = match_names(stocks$scientific_name[assessed], stocks$stock_id[assessed]),
    same_name_candidate = match_names(candidates$scientific_name, candidates$candidate_id)
  )
}

verify_ram <- function() {
  manifest <- read.csv("data-raw/provenance/shared/ram_legacy/sources.csv")
  for (i in seq_len(nrow(manifest))) {
    path <- file.path("source_cache", manifest$cache_folder[i], manifest$file[i])
    stopifnot(file.size(path) == manifest$bytes[i],
              digest::digest(file = path, algo = "sha256") == manifest$sha256[i])
  }
  reviewed <- read.csv("data-raw/source_reviews/shared/ram_legacy_2026.csv")
  ids <- study_stocks(read_ram("v4.61"))
  stopifnot(length(ids) == 315L, !anyDuplicated(reviewed$ram_stock_id),
            setequal(ids, reviewed$ram_stock_id))
  inventory <- screen_ram(read_ram("v4.66"), ids)
  inventory$reviewed_follow_up <- reviewed$follow_up[match(inventory$ram_stock_id, reviewed$ram_stock_id)]
  stopifnot(setequal(inventory$reviewed_follow_up[!is.na(inventory$reviewed_follow_up) &
                                                  nzchar(inventory$reviewed_follow_up)],
                     reviewed$follow_up[nzchar(reviewed$follow_up)]))
  stopifnot(nrow(inventory) == 1438L, !anyDuplicated(inventory$ram_stock_id))
  inventory
}

if (sys.nframe() == 0L) {
  inventory <- verify_ram()
  dir.create("results", showWarnings = FALSE)
  write.csv(inventory, "results/ram_legacy_v4.66.csv", row.names = FALSE,
            na = "", fileEncoding = "UTF-8")
  message("Verified 315 reviewed stocks. Screened ", nrow(inventory), " RAM identifiers.")
}

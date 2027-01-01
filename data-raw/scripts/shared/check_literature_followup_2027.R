# Run from the repository root. The dated crosswalks preserve the original screen.
read_text <- function(path) {
  read.csv(path, colClasses = "character", fileEncoding = "UTF-8", na.strings = NULL)
}
crosswalk <- function(name) {
  read_text(file.path("data-raw", "source_reviews", "shared", paste0(name, ".csv")))
}
units <- unique(read_text("database/assessments.csv")$stock_id)
register <- read_text("database/candidates.csv")
linked <- register[register$matched_stock_id %in% units, ]
has_run <- function(keys, field = "candidate_id") {
  ids <- linked[[field]]
  vapply(strsplit(keys, "|", fixed = TRUE), function(x) {
    any(trimws(x) %in% ids[nzchar(ids)])
  }, logical(1))
}

ram <- crosswalk("ram_legacy_2026")
edgar <- crosswalk("edgar_2024")
marshall <- crosswalk("marshall_2025")
ices <- crosswalk("ices_studies_2026")
stopifnot(!anyDuplicated(ices$stock_code), !anyDuplicated(ram$ram_stock_id))

# Area and species checks recorded in the two RAM follow-up reviews.
reviewed <- c(
  PCOD5ABCD = "dfo_pacific_cod_5abcd", PCODWCVANI = "dfo_pacific_cod_3cd",
  RSOLEHSTR = "dfo_rock_sole_5cd", CHTRACCH = "sprfmo_chilean_jack_mackerel",
  SNAPSAUSNSG = "sardi_snapper_sgwc", SNAPSAUSSSG = "sardi_snapper_sgwc",
  SNAPSAUSSGSV = "sardi_snapper_gsv", "ANCHMEDGSA17-18" = "gfcm_anchovy_adriatic",
  "SARDMEDGSA17-18" = "gfcm_sardine_adriatic"
)
first <- subset(ram, nzchar(follow_up))
reviewed <- c(reviewed, setNames(first$follow_up, first$ram_stock_id))
stopifnot(all(names(reviewed) %in% ram$ram_stock_id[ram$screen == "No obvious match"]),
          all(reviewed %in% units))

# A flagged boundary cannot be resolved by finding a related record.
print(with(ram, table(screen, status = ifelse(screen == "Check overlap", "check_unit",
  ifelse(possible_saio_stock_id %in% units | has_run(possible_candidate_id) |
    ram_stock_id %in% names(reviewed), "linked", "unlinked")))))
print(with(edgar, table(screen, status = ifelse(screen == "boundary_check", "check_unit",
  ifelse(stock_id %in% units | has_run(candidate_unit_id, "candidate_unit_id"),
    "linked", "unlinked")))))
print(with(marshall, table(screening, linked = prior_stock_id %in% units |
  has_run(candidate_id))))

# Boundary checks remain separate even when a related unit exists.
status <- ifelse(ices$match_basis == "review_unit", "check_unit",
  ifelse(ices$stock_id %in% units | has_run(ices$candidate_id), "assessment", "candidate"))
groups <- with(ices, list(
  Winker = winker_inventory == "TRUE",
  Albertsen = albertsen_inventory == "TRUE",
  Albertsen_included = albertsen_included == "TRUE",
  Drouineau = as.integer(drouineau_included_series) > 0
))
groups$combined <- groups$Winker | groups$Drouineau
groups$all <- rep(TRUE, nrow(ices))
print(t(vapply(groups, function(keep) {
  c(codes = sum(keep), assessment = sum(keep & status == "assessment"),
    candidate = sum(keep & status == "candidate"), check_unit = sum(keep & status == "check_unit"))
}, integer(4))))

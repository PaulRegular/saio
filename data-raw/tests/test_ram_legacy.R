review <- read.csv("data-raw/source_reviews/shared/ram_legacy_2026.csv", colClasses = "character")
register <- read.csv("database/candidates.csv", colClasses = "character")
stocks <- read.csv("database/stocks.csv", colClasses = "character")
keys <- function(x) unique(unlist(strsplit(x[nzchar(x)], " | ", fixed = TRUE)))
expected <- c("Candidate lead" = 73L, "Check overlap" = 30L,
              "Likely represented" = 134L, "No obvious match" = 78L)
follow <- review[nzchar(review$follow_up), ]
selected <- register[match(follow$follow_up, register$candidate_unit_id), ]
stopifnot(
  nrow(review) == 315L, !anyDuplicated(review$ram_stock_id),
  all(as.integer(table(review$screen)[names(expected)]) == expected),
  all(keys(review$possible_saio_stock_id) %in% stocks$stock_id),
  all(keys(review$possible_candidate_id) %in% register$candidate_id),
  setequal(follow$ram_stock_id, c("HAKESPPSAF", "RSROCKBCWN", "RSROCKBCWS", "MENATGM")),
  !anyDuplicated(follow$follow_up), identical(selected$candidate_unit_id, follow$follow_up),
  all(selected$screening_status == "screened"), all(nzchar(selected$detailed_source_url)),
  all(follow$screen == "No obvious match")
)
message("RAM list, provisional matches and four distinct follow-ups verified.")

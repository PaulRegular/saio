# Run from the repository root. Pass assessment IDs to restrict the screen.
# Output is an exception list for source review, not a list of edits to make.
source("data-raw/scripts/shared/read_curation_database.R")
source("data-raw/scripts/shared/screen_values.R")

screen_database <- function(ids = character(), directory = "database") {
  read <- .saio_local_tables(directory)$read
  available <- read("assessments")$assessment_id
  if (!length(ids)) ids <- available
  unknown <- setdiff(ids, available)
  if (length(unknown)) stop("Unknown assessment IDs: ", paste(unknown, collapse = ", "))
  ids <- unique(ids)
  # Scan each table once. Index the rows before subsetting by assessment.
  by_id <- function(tab) {
    rows <- read(tab, ids, "assessment_id")
    ix <- split(seq_len(nrow(rows)), rows$assessment_id)
    function(id) rows[ix[[id]], , drop = FALSE]
  }
  inputs <- by_id("inputs")
  outputs <- by_id("outputs")
  result <- lapply(ids, function(id) screen_values(inputs(id), outputs(id)))
  message("Screened ", length(ids), " assessments. ",
          sum(vapply(result, nrow, integer(1)) > 0), " have flags to review.")
  do.call(rbind, result)
}

if (sys.nframe() == 0L) {
  findings <- screen_database(commandArgs(trailingOnly = TRUE))
  write.csv(findings, stdout(), row.names = FALSE)
}

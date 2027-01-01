# Run only after the stock-specific imports. This code never fits a model.
us_read_tables <- function(ids, outputs = TRUE) {
  source("data-raw/scripts/shared/read_curation_database.R", local = TRUE)
  db <- .saio_local_tables("database")
  selected <- function(name) db$read(name, ids, "assessment_id")
  result <- list(assessments = selected("assessments"), inputs = selected("inputs"))
  if (outputs) result$outputs <- selected("outputs")
  stopifnot(setequal(result$assessments$assessment_id, ids))
  result
}

us_verify_file <- function(path, hash) {
  if (!file.exists(path) || !identical(digest::digest(readBin(path, "raw", file.size(path)),
        algo = "sha256", serialize = FALSE), tolower(hash))) stop("Source mismatch: ", path)
  invisible(path)
}

# Compare the exact values, all dimensions, units and provenance. Treat empty
# fields equivalently after a complete CSV round trip. Avoid partial appends.
us_check_rows <- function(actual, expected) {
  stopifnot(identical(names(actual), names(expected)), nrow(actual) == nrow(expected))
  text <- function(z) ifelse(is.na(z), "", as.character(z))
  row_key <- function(d) {
    keys <- intersect(c("assessment_id","type","measure","observation_id",
                        "year","age","age_error","length_bin"), names(d))
    do.call(paste, c(lapply(d[keys], text), sep = "\r"))
  }
  a <- row_key(actual)
  b <- row_key(expected)
  stopifnot(!anyDuplicated(a), !anyDuplicated(b), setequal(a, b))
  actual <- actual[match(b, a), , drop = FALSE]
  for (col in names(expected)) {
    x <- actual[[col]]
    y <- expected[[col]]
    if (is.numeric(y)) {
      if (!isTRUE(all.equal(as.numeric(x), as.numeric(y), tolerance = 1e-12)))
        stop("Numeric differences in ", col)
    } else if (!identical(text(x), text(y))) stop("Source differences in ", col)
  }
  invisible(TRUE)
}

us_check_or_add <- function(bundle, tables, marker, mode) {
  have <- logical(length(bundle))
  stopifnot(mode %in% c("verify", "preview", "write"))
  for (k in seq_along(bundle)) {
    name <- names(bundle)[k]
    target <- bundle[[k]]
    current <- tables[[name]]
    ix <- which(startsWith(current$source_reference, marker))
    have[k] <- length(ix) > 0
    stopifnot(identical(names(target), names(current)), all(is.finite(target$value)))
    if (have[k] || mode == "verify") us_check_rows(current[ix, , drop = FALSE], target)
    message(name, " rows ", nrow(target), if (have[k]) " already verified" else " ready")
  }
  if (any(have) && !all(have)) stop("Partial prior recovery. Review before continuing.")
  if (mode == "write" && !any(have)) {
    for (name in names(bundle)) {
      utils::write.table(bundle[[name]], file.path("database", paste0(name, ".csv")),
        append = TRUE, sep = ",", row.names = FALSE, col.names = FALSE,
        na = "", qmethod = "double")
    }
  }
  invisible(bundle)
}

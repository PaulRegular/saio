# The register is a subset of the assessment catalogue. A source check can
# cover several runs, but each run has only one current account of its review.
register <- read.csv("data-raw/validation.csv", colClasses = "character", fileEncoding = "UTF-8")
assessments <- read.csv("database/assessments.csv", colClasses = "character")
stopifnot(
  identical(names(register), c("assessment_id", "reviewed_on", "status",
                                "source_test", "checks", "limitations")),
  all(complete.cases(register)),
  all(vapply(register, function(x) all(nzchar(trimws(x))), logical(1))),
  !anyDuplicated(register$assessment_id),
  all(register$assessment_id %in% assessments$assessment_id),
  all(register$status %in% c("checked", "corrected")),
  all(as.character(as.Date(register$reviewed_on, "%Y-%m-%d")) == register$reviewed_on),
  all(basename(register$source_test) == register$source_test),
  all(file.exists(file.path("data-raw/tests", register$source_test)))
)
message(nrow(register), " assessment reviews linked to source checks.")

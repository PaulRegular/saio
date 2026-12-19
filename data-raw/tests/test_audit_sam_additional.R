# Rscript data-raw/tests/test_audit_sam_additional.R [assessment_id ...]
# Uses the working CSVs and cached sources. Depending on the cases selected,
# the source readers require jsonlite, xml2 and pdftools.
source("data-raw/scripts/shared/audit_sam.R")
source("data-raw/scripts/shared/audit_sam_additional.R")
ids <- commandArgs(trailingOnly = TRUE)
if (!length(ids)) ids <- additional_sam_ids
stopifnot(!anyDuplicated(ids), all(ids %in% additional_sam_ids))
db <- read_sam_sources(ids)
results <- do.call(rbind, lapply(ids, audit_additional_sam, db = db))
print(results, row.names = FALSE)
if (setequal(ids, additional_sam_ids)) source("data-raw/tests/test_audit_report_settings.R")

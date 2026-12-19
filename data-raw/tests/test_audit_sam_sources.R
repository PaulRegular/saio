# Rscript data-raw/tests/test_audit_sam_sources.R [assessment_id ...]
# Requires the working CSVs and cached source files. The saithe audit uses
# pdftools and the plaice audit uses xml2.
source("data-raw/scripts/shared/audit_sam.R")
ids <- commandArgs(trailingOnly = TRUE)
if (!length(ids)) ids <- sam_source_ids
stopifnot(!anyDuplicated(ids), all(ids %in% sam_source_ids))
results <- audit_sam_sources(read_sam_sources(ids), ids)
print(results, row.names = FALSE)
if (any(nzchar(results$errors))) stop("SAM source discrepancies above.", call. = FALSE)
stopifnot(all(results$inputs > 0L), all(results$assumptions > 0L), all(results$outputs > 0L))

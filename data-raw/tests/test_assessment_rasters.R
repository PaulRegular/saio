source("data-raw/scripts/ck_dfo_morhua_3ps/cod_3ps_figures.R")
source("data-raw/scripts/dfo_sgsl_winter_flounder_4t/winter_figure.R")
source("data-raw/scripts/mpi_ling_lin34/ling_34_figures.R")
source("data-raw/scripts/dfo_white_hake_4t/white_hake_figures.R")

from_figures <- rbind(
  cod_3ps_figures("source_cache/ck_dfo_morhua_3ps/dfo_cod_3ps_2024/Fs70-5-2026-051-eng.pdf"),
  winter_figure(file.path("source_cache/dfo_sgsl_winter_flounder_4t/dfo_4t_winter_flounder_2019",
    "dfo_2019_026_winter_flounder_assessment.pdf")),
  ling_34_figures("source_cache/mpi_ling_lin34/mpi_ling_lin34_2025/FAR-2025-48-LIN3-4-assessment.pdf"),
  white_hake_figures("source_cache/dfo_white_hake_4t/dfo_white_hake_4t_2024/research_document_2025_008.pdf")
)

source("data-raw/scripts/shared/read_curation_database.R")
ids <- unique(from_figures$assessment_id)
rows <- .saio_local_tables("database")$read("outputs", ids, "assessment_id")
x <- rows[rows$source_type == "digitized", ]
key <- function(d) {
  label <- function(x) ifelse(is.na(x), "", as.character(x))
  paste(d$assessment_id, d$measure, d$year, label(d$age), label(d$age_group))
}
ix <- match(key(from_figures), key(x))
stopifnot(!anyNA(ix), !anyDuplicated(ix), nrow(from_figures) == 431L,
  !anyDuplicated(key(rows[rows$year %in% 1959:2024 & rows$measure %in%
    unique(from_figures$measure), ])))
for (field in c("type", "unit", "value", "lwr", "upr", "source_reference", "notes")) {
  stopifnot(isTRUE(all.equal(x[[field]][ix], from_figures[[field]], check.attributes = FALSE)))
}
stopifnot(all(is.na(x$se[ix])),
  all(x$lwr[ix] < x$value[ix] & x$value[ix] < x$upr[ix], na.rm = TRUE))
cat("Reproduced 431 digitized estimates from four assessment reports.\n")

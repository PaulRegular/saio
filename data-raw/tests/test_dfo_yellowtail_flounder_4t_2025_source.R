root <- "."
source("data-raw/scripts/shared/read_curation_database.R")
tables <- .saio_local_tables("database")
read_table <- function(name) {
  if (name == "stocks") return(tables$read(name, "dfo_yellowtail_flounder_4t", "stock_id"))
  tables$read(name, "dfo_yellowtail_flounder_4t_2025", "assessment_id")
}

stock <- subset(read_table("stocks"), stock_id == "dfo_yellowtail_flounder_4t")
assessment <- subset(read_table("assessments"),
  assessment_id == "dfo_yellowtail_flounder_4t_2025")
assumptions <- subset(read_table("assumptions"),
  assessment_id == "dfo_yellowtail_flounder_4t_2025")
inputs <- subset(read_table("inputs"),
  assessment_id == "dfo_yellowtail_flounder_4t_2025")
outputs <- subset(read_table("outputs"),
  assessment_id == "dfo_yellowtail_flounder_4t_2025")
candidate <- subset(utils::read.csv(file.path(root, "database/candidates.csv"),
  stringsAsFactors = FALSE, check.names = FALSE),
  candidate_id == "DFO:Gulf:Yellowtail Flounder - NAFO 4T")
review <- paste(readLines(file.path(root, "data-raw/source_reviews/dfo_yellowtail_flounder_4t.md")), collapse = "\n")
source_review <- paste(readLines(file.path(root, "data-raw/source_reviews/dfo_yellowtail_flounder_4t.md")), collapse = " ")

b <- subset(outputs, measure == "biomass_age_5plus")
m <- subset(outputs, measure == "mean_natural_mortality")
f <- subset(outputs, measure == "fishing_mortality_age_4_10plus")
fig <- subset(outputs, source_type == "digitized")

stopifnot(
  nrow(stock) == 1L,
  stock$scientific_name == "Myzopsetta ferruginea",
  stock$ocean == "Northwest Atlantic",
  nrow(assessment) == 1L,
  assessment$terminal_year == 2025L,
  assessment$inputs_status == "partial",
  assessment$outputs_status == "partial",
  nrow(assumptions) == 10L,
  grepl("annual mean M over all ages", assumptions$notes[assumptions$component == "M"]),
  nrow(inputs) == 0L,
  nrow(outputs) == 85L,
  nrow(fig) == 81L, all(grepl("Figure 1[BC], p. 4", fig$source_reference)),
  all(is.na(fig$lwr) & is.na(fig$upr) & is.na(fig$se)),
  setequal(b$year, 1985:2025), all(b$unit == "t"), all(b$age_group == "5+"),
  b$value[b$year == 2025] == 8269,
  b$lwr[b$year == 2025] == 5666,
  b$upr[b$year == 2025] == 10872,
  b$source_type[b$year == 2025] == "official_document",
  all(b$value[b$year >= 1997] < 25800),
  all(b$value[b$year >= 2021] >= 7100 & b$value[b$year >= 2021] <= 10400),
  setequal(m$year, 1985:2025), all(m$unit == "per year"),
  all(m$age_group == "all ages"), all(m$value > .6 & m$value < .85),
  m$year[which.max(m$value)] == 2009,
  setequal(f$year, 2023:2025), all(f$value == 0),
  nrow(candidate) == 1L,
  candidate$import_status == "partial",
  candidate$matched_stock_id == "dfo_yellowtail_flounder_4t",
  grepl("age-5+ biomass for 1985-2024", candidate$output_evidence, fixed = TRUE),
  grepl("mean M over all ages for 1985-2025", candidate$mortality_evidence, fixed = TRUE),
  grepl("Numerical model inputs, age-specific outputs and recruitment scale remain unresolved",
    candidate$decision_reason, fixed = TRUE),
  grepl("stock_id = dfo_yellowtail_flounder_4t", source_review, fixed = TRUE),
  grepl("no numerical input rows", source_review, fixed = TRUE),
  grepl("redirected\\s+to a Government Publications archive notice", source_review),
  grepl("not spawning-stock biomass", review, fixed = TRUE),
  grepl("currently redirects", review, fixed = TRUE)
)

cat("DFO NAFO 4T yellowtail flounder 2025 partial-source import checks passed.\n")

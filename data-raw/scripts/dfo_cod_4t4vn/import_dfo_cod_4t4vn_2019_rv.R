# Run from the SAIO root with a staging CSV path. Only the 1980 and 1985
# September RV weights and biomass indices were missing from the original
# 2019 import. The survey age proportions were already present for both years.
cod_4t_rv_additions <- function() {
  report <- "source_cache/dfo_cod_4t4vn/dfo_cod_4t4vn_2024/40805542.pdf"
  pages <- pdftools::pdf_text(report)
  stopifnot(grepl("Table 5. Mean numbers per tow", pages[38], fixed = TRUE),
    grepl("Table 7. Mean weight (kg) at age", pages[42], fixed = TRUE))

  years <- c(1980L, 1985L)
  ages <- 2:11
  annual <- function(page, labels) {
    lines <- trimws(strsplit(pages[page], "\n", fixed = TRUE)[[1]])
    rows <- grep("^(1980|1985) +", lines, value = TRUE)
    tab <- read.table(text = rows, row.names = 1L, na.strings = "-")
    stopifnot(identical(rownames(tab), as.character(years)), ncol(tab) == length(labels))
    colnames(tab) <- labels
    values <- as.matrix(tab[, as.character(ages)])
    stopifnot(all(is.finite(values)), all(values >= 0))
    values
  }
  numbers <- annual(38, c(0:15, "16+", "0+", "3+", "5+"))
  weights <- annual(42, 1:15)
  biomass <- rowSums(numbers * weights)

  schema <- read.csv(text = readLines("database/inputs.csv", n = 1L), check.names = FALSE)
  out <- schema[rep(NA_integer_, length(weights) + length(years)), ]
  out$assessment_id <- "dfo_cod_4t4vn_2019"
  out$survey <- "DFO September RV survey"
  out$season <- "September"
  out$sampling_time <- 0.75
  out$year_basis <- "calendar_year"
  out$year <- c(rep(years, each = length(ages)), years)
  out$age <- c(rep(ages, length(years)), rep(NA_integer_, length(years)))
  out$value <- c(t(weights), biomass)
  index <- is.na(out$age)
  out$type <- ifelse(index, "index", "weight")
  out$measure <- ifelse(index, "total_biomass", "weight_at_age")
  out$basis <- ifelse(index, "biomass", "kg_per_fish")
  out$unit <- ifelse(index, "kg per tow", "kg per fish")
  out$source_type <- ifelse(index, "reconstructed_source_input", "official_table")
  out$source_reference <- paste0("DFO Research Document 2019/038, ",
    ifelse(index, "Table 5, p. 34; ", ""), "Table 7, pp. 38-39")
  out$transformation[index] <- paste0("Sum over ages 2-11 of Table 5 mean numbers per tow ",
    "at age multiplied by Table 7 mean weight at age (kg per fish), year ", years, ".")
  out$notes <- ifelse(index,
    paste("Reconstructed age-aggregated survey biomass index. The report describes this as",
      "the fitted trawlable-biomass index; aggregate values are not tabulated directly."),
    paste("Survey-specific mean weight at age used with the corresponding numbers per tow",
      "to reconstruct the assessment's age-aggregated biomass index; fitted survey ages 2-11."))
  out
}

if (sys.nframe() == 0L) {
  path <- commandArgs(trailingOnly = TRUE)
  stopifnot(length(path) == 1L, !file.exists(path))
  write.csv(cod_4t_rv_additions(), path, row.names = FALSE, na = "")
}

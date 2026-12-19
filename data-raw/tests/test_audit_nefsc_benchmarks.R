# US Atlantic benchmarks. Read age columns directly from the printed tables.
source("data-raw/scripts/shared/read_curation_database.R")
source("data-raw/scripts/shared/audit_values.R")
ids <- c("nefsc_atlantic_mackerel_2018", "nefsc_scup_2015")
read_series <- function(table) .saio_local_tables("database")$read(table, ids, "assessment_id")

printed <- function(report, number, years) {
  start <- grep(paste0("^Table A", number, "[.:]"), report)[1]
  ends <- grep("^Table A[0-9]+[.:]|^Table A19 Recreational", report)
  body <- report[(start + 1L):(min(ends[ends > start]) - 1L)]
  rows <- grep("^(19|20)[0-9]{2} +[0-9]", body, value = TRUE)
  mat <- as.matrix(read.table(text = gsub(",", "", rows), row.names = 1L))
  stopifnot(identical(rownames(mat), as.character(years)))
  mat
}

compare <- function(rows, mat, ages, label) {
  colnames(mat) <- ages
  issues <- audit_age_matrix(rows, mat)
  if (nrow(issues)) {
    print(head(issues))
    stop(label, " differs in ", nrow(issues), " cells.")
  }
}
annual <- function(o, key, values) {
  records <- subset(o, measure == key)
  stopifnot(!anyDuplicated(records$year), nrow(records) == length(values),
            all(records$value == values[as.character(records$year)]))
}

check_benchmarks <- function(inputs, outputs) {
  mackerel <- trimws(readLines(file.path("source_cache/nefsc_atlantic_mackerel",
    ids[1], "assessment.txt"), encoding = "UTF-8", warn = FALSE))
  i <- subset(inputs, assessment_id == ids[1])
  o <- subset(outputs, assessment_id == ids[1])
  for (number in c(4, 28, 33, 38, 39)) {
    rows <- subset(i, grepl(paste0("Table A", number, ","), source_reference))
    years <- if (number == 38) 1974:2008 else if (number == 39) 2009:2016 else 1968:2016
    compare(rows, printed(mackerel, number, years), 1:10, paste("Mackerel A", number))
  }
  stopifnot(sum(i$type == "M") == 10L, all(i$value[i$type == "M"] == .2))
  summary <- printed(mackerel, 42, 1968:2016)
  n <- printed(mackerel, 43, 1968:2016)
  compare(subset(o, measure == "numbers_at_age"), n, 1:10, "Mackerel N")
  compare(subset(o, measure == "fishing_mortality_at_age"),
          printed(mackerel, 45, 1968:2016), 1:10, "Mackerel F")
  annual(o, "SSB", summary[, 2])
  annual(o, "recruitment", n[, 1])
  annual(o, "Fbar", summary[, 4])

  scup <- trimws(readLines(file.path("source_cache/ck_nefsc_saw_chrysops_usatl",
    ids[2], "NEFSC_15-08_60th_SAW_Assessment_Report.txt"), encoding = "UTF-8", warn = FALSE))
  i <- subset(inputs, assessment_id == ids[2])
  o <- subset(outputs, assessment_id == ids[2])
  plus <- o$age_group %in% "7+"
  stopifnot(sum(plus) == 62L, all(is.na(o$age[plus])))
  o$age[plus] <- 7L
  years <- 1984:2014
  # Fishery tables report ages 0–10. Model outputs have a 7+ group.
  for (number in c(13, 16, 18, 20, 24)) {
    rows <- subset(i, grepl(paste0("Table A", number, ","), source_reference))
    compare(rows, printed(scup, number, years), 0:10, paste("Scup A", number))
  }
  stopifnot(sum(i$type == "M") == 8L, all(i$value[i$type == "M"] == .2))
  index <- subset(i, survey == "NEFSC fall trawl survey" & year == 1984 & age < 5)
  stopifnot(identical(index$value[order(index$age)], c(50.28, 9.19, .34, .12, .01)))
  compare(subset(o, measure == "numbers_at_age"), printed(scup, 56, years), 0:7, "Scup N")
  compare(subset(o, measure == "fishing_mortality_at_age"),
          printed(scup, 57, years), 0:7, "Scup F")
  summary <- printed(scup, 55, years)
  annual(o, "SSB", summary[, 1])
  annual(o, "recruitment", summary[, 2])
  cat("Mackerel and scup age tables agree with the published years and ages.\n")
}

check_benchmarks(read_series("inputs"), read_series("outputs"))

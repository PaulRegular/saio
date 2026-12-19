# The 66th SAW report, F2018_BASE_V2. Read the printed rows independently
# of the importer, including the explicit 7+ column in Table A32.
source("data-raw/scripts/shared/audit_values.R")
source("data-raw/scripts/shared/read_curation_database.R")
id <- "nefsc_summer_flounder_2018"
report <- readLines(file.path("source_cache", "nefsc_summer_flounder", id,
                              "assessment.txt"), encoding = "UTF-8", warn = FALSE)
report <- trimws(report)

table_lines <- function(number) {
  start <- grep(paste0("^Table A", number, "\\. "), report)[1L]
  end <- grep("^Table A[0-9]+\\. ", report)
  report[(start + 1L):(min(end[end > start]) - 1L)]
}

annual <- function(number, years = 1982:2017) {
  lines <- table_lines(number)
  rows <- grep("^(19|20)[0-9]{2} +[0-9]", lines, value = TRUE)
  x <- as.matrix(read.table(text = gsub(",", "", rows), row.names = 1L))
  stopifnot(identical(rownames(x), as.character(years)))
  x
}

bigelow <- function(number, years) {
  lines <- table_lines(number)
  head <- grep("^(19|20)[0-9]{2} +0 +1 +2 ", lines)
  stopifnot(identical(substr(lines[head], 1, 4), as.character(years)))
  big <- grep("^BIG +[0-9]", lines, value = TRUE)
  x <- as.matrix(read.table(text = sub("^BIG +", "", big)))
  rownames(x) <- years
  x[, 1:8]
}

plus <- function(x) cbind(x[, 1:7], rowSums(x[, 8:11]))
catch <- list(
  "Commercial landings" = plus(annual(3) + annual(6)),
  "Commercial discards" = plus(annual(10)),
  "Recreational landings" = plus(annual(23)),
  "Recreational discards" = plus(annual(28)),
  "Published total" = annual(32)[, c(1:7, 13)]
)
summary87 <- annual(87)
numbers <- annual(89)

check_summer <- function(db) {
  i <- db$inputs
  o <- db$outputs
  check <- function(rows, matrix) {
    colnames(matrix) <- c(0:6, "7+")
    nrow(audit_age_matrix(rows, matrix))
  }
  differences <- c(
    vapply(names(catch), function(fleet_name) {
      check(subset(i, type == "catch" & fleet == fleet_name), catch[[fleet_name]])
    }, integer(1)),
    spring = check(subset(i, type == "index" & season == "spring"), bigelow(40, 2009:2017)),
    fall = check(subset(i, type == "index" & season == "fall"), bigelow(41, 2009:2016)),
    maturity = check(subset(i, type == "maturity"), annual(86, 1982:2016)),
    F = check(subset(o, measure == "fishing_mortality_at_age"), annual(88)),
    N = check(subset(o, measure == "numbers_at_age"), numbers[, 1:8])
  )
  for (metric in c("SSB", "recruitment", "total_numbers")) {
    z <- subset(o, measure == metric)
    expected <- switch(metric, SSB = summary87[, 1], recruitment = summary87[, 2],
                       total_numbers = rowSums(numbers[, 1:8]))
    stopifnot(nrow(z) == 36L, !anyDuplicated(z$year))
    differences[metric] <- sum(z$value != expected[as.character(z$year)])
  }
  # Table A90, November spawning weights and fixed M at ages 0–7+.
  at_age <- function(type_name) {
    x <- subset(i, type == type_name)
    x$value[order(x$age)]
  }
  stopifnot(identical(at_age("weight"), c(.201, .431, .693, .895, 1.137, 1.413, 1.758, 1.964)),
            identical(at_age("M"), c(.26, .26, .26, .25, .25, .25, .25, .24)),
            all(numbers[, 1] == summary87[, 2]),
            all(abs(numbers[, 9] - rowSums(numbers[, 1:8])) <= 4))
  differences
}

differences <- check_summer(read_database("database", assessment_id = id))
if (any(differences)) {
  print(differences[differences > 0])
  stop("Summer flounder values differ from the original report.")
}
cat("Summer flounder inputs and outputs match the 66th SAW report by year and age.\n")

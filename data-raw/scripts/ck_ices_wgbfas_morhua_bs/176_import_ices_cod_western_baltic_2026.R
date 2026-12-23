base <- "."
db <- file.path(base, "database")
cache <- file.path(base, "source_cache/ck_ices_wgbfas_morhua_bs/ices_cod_western_baltic_2026")
id <- "ices_cod_western_baltic_2026"
old_id <- "ices_cod_western_baltic_2025"
source_url <- "https://literatur.thuenen.de/digbib_extern/dn071152.pdf"
pdf <- file.path(cache, "wgbfas_2026_report.pdf")
pdf_raw <- readBin(pdf, what = "raw", n = file.info(pdf)[["size"]])
stopifnot(tolower(digest::digest(pdf_raw, algo = "sha256", serialize = FALSE)) ==
  "7e8a6ac51f72abf7d1f026e0997f764267f07690cb2b78e32e073e13fd658732")
text <- readLines(file.path(cache, "wgbfas_2026_report.txt"), warn = FALSE, encoding = "UTF-8")
section <- function(start, end) {
  a <- grep(start, text, fixed = TRUE); b <- grep(end, text, fixed = TRUE)
  a <- a[a > 3000][1]; b <- b[b > a][1]
  stopifnot(!is.na(a), !is.na(b)); text[seq.int(a + 1L, b - 1L)]
}
rows <- function(lines, ncol) {
  lines <- trimws(lines[grepl("^\\s*(19[0-9]{2}|20[0-9]{2})\\s+", lines)])
  x <- strsplit(lines, "[[:space:]]+")
  stopifnot(all(lengths(x) == ncol), !anyDuplicated(vapply(x, `[`, "", 1)))
  do.call(rbind, lapply(x, function(z) {
    z[z == "NA"] <- NA_character_
    as.numeric(z)
  }))
}
catch <- rows(section("Table 2.3.15.", "Table 2.3.16."), 8L)
land_lines <- section("Table 2.3.16.", "Table. 2.3.17.")
land_weight <- rows(sub("^(\\s*2025)\\s+", "\\1 NA ", land_lines), 8L)
discard_lines <- section("Table. 2.3.17.", "Table 2.3.18.")
shared <- grep("^\\s*1985-2014\\s+", discard_lines, value = TRUE)
stopifnot(length(shared) == 1L)
discard_weight <- rows(c(paste(1985:2014, sub("^\\s*1985-2014", "", shared)),
                         gsub("*", "", discard_lines, fixed = TRUE)), 6L)
catch_weight_lines <- section("Table 2.3.18.", "Table 2.3.19."); catch_weight_lines <- sub("^(\\s*202[45].*)$", "\\1 NA", catch_weight_lines); catch_weight <- rows(catch_weight_lines, 8L)
stock_weight_lines <- section("Table 2.3.19.", "Table 2.3.20."); stock_weight_lines <- sub("^(\\s*202[45].*)$", "\\1 NA", stock_weight_lines); stock_weight <- rows(stock_weight_lines, 9L)
q1 <- rows(section("Table 2.3.22b.", "Table 2.3.22c."), 5L)
q4 <- rows(section("Table 2.3.22c.", "Table 2.3.23."), 6L)
fej <- rows(section("Table 2.3.22a.", "Table 2.3.22b."), 2L)
summary <- rows(section("Table 2.3.23.", "Table 2.3.24."), 13L)
nlines <- section("Table 2.3.24.", "Table 2.3.25.")
# The final year has no published age-0 value; retain it as missing.
nlines <- sub("^(\\s*2026)\\s+", "\\1 NA ", nlines)
n <- rows(nlines, 9L)
reported_f <- rows(section("Table 2.3.25.", "Table 2.3.26."), 6L)
harvest_start <- grep('Table 2.3.26.', text, fixed=TRUE); harvest_start <- harvest_start[harvest_start > 3000][1]
harvest_lines <- text[seq.int(harvest_start + 1L, length(text))]
harvest <- rows(head(harvest_lines[grepl('^\\s*(19[0-9]{2}|20[0-9]{2})\\s+', harvest_lines)], 41L), 2L)

stopifnot(identical(as.integer(catch[,1]),1985:2025),
  identical(as.integer(summary[,1]),1985:2026), identical(as.integer(n[,1]),1985:2026),
  identical(as.integer(reported_f[,1]),1985:2025), catch[41,2] == 46,
  identical(as.integer(land_weight[,1]),1985:2025), identical(as.integer(discard_weight[,1]),1985:2025),
  identical(as.integer(catch_weight[,1]),1985:2025), identical(as.integer(stock_weight[,1]),1985:2025),
  summary[42,2] == 1678, summary[42,5] == 2287, is.na(n[42,2]), n[42,3] == 1678,
  q1[nrow(q1),1] == 2026, q1[nrow(q1),2] == 352,
  q4[nrow(q4),1] == 2025, q4[nrow(q4),2] == 398, identical(as.integer(harvest[,1]),1985:2025), tail(harvest[,2],1) == 0.028)
blank <- function(file, n) {
  cols <- names(read.csv(text = readLines(file.path(db, file), n = 1, warn = FALSE), check.names = FALSE))
  x <- as.data.frame(matrix("", n, length(cols)), stringsAsFactors = FALSE)
  names(x) <- cols; x$assessment_id <- id; x
}
source("data-raw/scripts/shared/pacific_tables.R")
source("data-raw/scripts/shared/ices_cod_states.R")
fit <- ices_cod_fit("ck_ices_wgbfas_morhua_bs", id, "WBCod2026")
model_url <- "https://stockassessment.org/datadisk/stockassessment/userdirs/user3/WBCod2026/run/model.RData"
d <- fit$data
reported <- is.finite(n[, -1])
catch_rows <- d$aux[, "fleet"] == 1
stopifnot(all(d$years == 1985:2026), sum(reported) == 335L,
  max(abs(exp(t(fit$pl$logN))[reported] - n[, -1][reported])) <= 0.5,
  all(fit$conf$keyLogFsta[1, ] == c(-1, 0:4, 4, 4)),
  fit$conf$maxAgePlusGroup[1] == 1,
  all(d$sampleTimes == c(0, 0.8477816, 0.1653494, 0.85)),
  all(as.character(fit$conf$obsCorStruct) == c("ID", "ID", "AR", "ID")),
  all(as.character(fit$conf$obsLikelihoodFlag) == "LN"),
  all(d$weight[catch_rows] == ifelse(d$aux[catch_rows, "year"] < 2020, 1, 0.1)),
  sum(d$aux[, "fleet"] %in% 2:3 & d$aux[, "year"] < 2001 & is.finite(d$logobs)) == 30)

# Match the year, fleet and age in the report to the likelihood input.
# Keep model-missing observations blank even when the report prints zero.
obs <- function(table, ages, j, label, number) {
  grid <- expand.grid(year = table[, 1], age = ages)
  i <- which(d$aux[, "fleet"] == j)
  pos <- i[match(paste(grid$year, grid$age), paste(d$aux[i, "year"], d$aux[i, "age"]))]
  value <- exp(d$logobs[pos])
  printed <- as.vector(table[, -1])
  changed <- is.finite(value) & abs(value - printed) > if (j == 4) .0501 else .501
  stopifnot(!anyNA(pos), !anyDuplicated(pos), setequal(pos[is.finite(value)], i[is.finite(d$logobs[i])]),
            all(printed[is.na(value)] == 0, na.rm = TRUE), all(is.na(value[is.na(printed)])), sum(changed) == if (j == 1) 2L else 0L)
  note <- switch(j, "Age 7 is the 7+ group.",
    "Age 4 is the pooled 4+ group. The report gives a 2001 start but earlier BITS observations are in SAM.",
    "Age 4 is the pooled 4+ group. The report gives a 2001 start but earlier BITS observations are in SAM.",
    "Pound net survey. No FEJUCS observation in 2012.")
  notes <- rep(note, nrow(grid))
  notes[is.na(value) & !is.na(printed)] <- paste(note, "Printed zero, missing in SAM.")
  notes[changed] <- paste(note, "Printed value", printed[changed], "thousand fish differs from SAM.")
  pacific_database_row("inputs", assessment_id = id, type = if (j == 1) "catch" else "index",
    measure = "numbers_at_age", basis = if (j == 1) "numbers" else "index_scale",
    fleet = if (j == 1) label else NA_character_, survey = if (j > 1) label else NA_character_,
    year = grid$year, year_basis = "calendar_year", age = grid$age, value = value,
    unit = if (j == 1) "thousand fish" else "native survey-index units",
    sampling_time = if (j > 1) d$sampleTimes[j] else NA_real_,
    source_type = "native_model", source_reference = paste(model_url, "and WGBFAS Table", number),
    transformation = "Exponentiated fit$data$logobs by year, fleet and age.", notes = notes)
}
inputs <- rbind(
  obs(catch, 1:7, 1, "Total catch", "2.3.15"),
  obs(q1, 1:4, 3, "BITS Q1", "2.3.22b"),
  obs(q4, 0:4, 2, "BITS Q4", "2.3.22c"),
  obs(fej, 0, 4, "FEJUCS", "2.3.22a")
)
i <- which(catch_rows & is.finite(d$logobs))
weights <- pacific_database_row("inputs", assessment_id = id, type = "catch",
  fleet = "Total catch", measure = "observation_likelihood_weight", basis = "relative_scale",
  year = d$aux[i, "year"], year_basis = "calendar_year", age = d$aux[i, "age"],
  value = d$weight[i], unit = "relative scale", source_type = "native_model",
  source_reference = model_url, transformation = "Copied fit$data$weight for observed catches.",
  notes = "Native observation weight. Its exact scale interpretation is unresolved.")

# Keep the table age ranges and identify any blanks or conflicting printed values.
weight_rows <- function(field, table, ages, number, measure, fleet = NA_character_) {
  x <- drop(d[[field]])[, as.character(ages), drop = FALSE]
  years <- as.integer(rownames(x))
  stopifnot(identical(years, if (field == "stockMeanWeight") 1985:2026 else 1985:2025),
            all(table[, 1] == years[seq_len(nrow(table))]))
  z <- pacific_matrix_long(x)
  printed <- table[cbind(match(z$year, table[, 1]), match(z$age, ages) + 1L)]
  blank <- is.na(printed) & z$year <= 2025
  changed <- !is.na(printed) & abs(printed - z$value) > .000501
  stopifnot(all(z$value[blank] == 0), sum(changed) == if (field == "stockMeanWeight") 7L else 0L)
  notes <- rep("Native mean weight. Age 7 represents 7+ where present.", nrow(z))
  notes[blank] <- "Blank in the published table. The native zero is a model input, not a measured mass."
  notes[z$year == 2026] <- "Final model year in SAM only. Age 7 represents 7+."
  notes[changed] <- paste("Printed weight", printed[changed], "kg differs from SAM.")
  if (field == "disMeanWeight") {
    notes[z$year <= 2014] <- "The report lists this same age vector once for 1985-2014."
    notes[z$year == 2024 & z$age %in% 4:5] <- "Three-year average in the published table."
  }
  pacific_database_row("inputs", assessment_id = id, type = if (is.na(fleet)) "weight" else "catch_weight",
    measure = measure, basis = "kg_per_fish", fleet = fleet, year = z$year, year_basis = "calendar_year",
    age = z$age, value = z$value, unit = "kg per fish", source_type = "native_model",
    source_reference = paste(model_url, "and WGBFAS Table", number),
    transformation = paste0("Copied fit$data$", field, " by year and age."), notes = notes)
}
fixed <- function(field, type, measure, basis, unit, number) {
  x <- d[[field]]
  stopifnot(identical(as.integer(colnames(x)), 0:7), all(x == rep(x[1, ], each = nrow(x))))
  pacific_database_row("inputs", assessment_id = id, type = type, measure = measure, basis = basis,
    age = 0:7, value = x[1, ], unit = unit, source_type = "native_model",
    source_reference = paste(model_url, "and WGBFAS Table", number),
    transformation = paste0("Stored the fixed fit$data$", field, " age vector once."),
    notes = "Applies throughout 1985-2026 in SAM. Age 7 represents 7+.")
}
inputs <- rbind(inputs, weights,
  weight_rows("landMeanWeight", land_weight, 1:7, "2.3.16", "landings_weight_at_age", "Commercial landings"),
  weight_rows("disMeanWeight", discard_weight, 1:5, "2.3.17", "discard_weight_at_age", "Discards"),
  weight_rows("catchMeanWeight", catch_weight, 1:7, "2.3.18", "weight_at_age", "Combined catch"),
  weight_rows("stockMeanWeight", stock_weight, 0:7, "2.3.19", "weight_at_age"),
  fixed("natMor", "M", "natural_mortality_at_age", "per_year", "per year", "2.3.21"),
  fixed("propMat", "maturity", "maturity_at_age", "proportion", "proportion", "2.3.20")
)

# Reported N excludes the final age-0 cell. Leave it missing.
ng <- which(reported, arr.ind = TRUE)
outputs <- pacific_database_row("outputs", assessment_id = id, type = "population",
  measure = "numbers_at_age", year = n[ng[, 1], 1], age = ng[, 2] - 1L,
  age_group = ifelse(ng[, 2] == 8, "7+", NA_character_), value = n[, -1][ng],
  unit = "thousand fish", source_type = "official_table",
  source_reference = paste0(source_url, "; Table 2.3.24"),
  notes = "Reported rounded estimate. No age-specific uncertainty supplied.")
aggregate <- function(cols, type, measure, unit, age = "") {
  o <- blank("outputs.csv", nrow(summary)); o$type <- type; o$measure <- measure; o$year <- summary[,1]
  o$age <- age; o$value <- summary[,cols[1]]; o$lwr <- summary[,cols[2]]; o$upr <- summary[,cols[3]]
  o$unit <- unit; o$source_type <- "official_table"; o$source_reference <- paste0(source_url,"; Table 2.3.23")
  o$notes <- "Reported low and high bounds; interval level not specified in table. Values are rounded. ICES advises relative trends due to mortality uncertainty."; o
}
# The captions say Z, but the table entries agree with F and its ages 3-5 mean.
stopifnot(all(fit$conf$fbarRange == c(3, 5)),
  max(abs(reported_f[, -1] - t(exp(fit$pl$logF[, 1:41])))) <= .000501,
  max(abs(summary[, 8:10] - stockassessment::fbartable(fit))) <= .000501)
fbar <- aggregate(8:10, "mortality", "Fbar", "per year")
fbar$age_group <- "3-5"
fbar$notes <- paste("Rounded mean F for ages 3-5 and reported limits match SAM fbartable",
  "despite the Zbar caption. ICES considers F unreliable for advice.")
outputs <- rbind(outputs, aggregate(2:4,"recruitment","recruitment","thousand fish",1),
  aggregate(5:7,"biomass","SSB","tonnes"), aggregate(11:13,"biomass","total_biomass","tonnes"), fbar)
hout <- blank("outputs.csv", nrow(harvest)); hout$type <- "mortality"; hout$measure <- "harvest_rate"; hout$year <- harvest[,1]; hout$value <- harvest[,2]; hout$unit <- "ratio"; hout$source_type <- "official_table"; hout$source_reference <- paste0(source_url, "; Table 2.3.26"); hout$notes <- "Published C/SSB ratio used for advice. It can exceed one. Its exact catch and timing convention is unresolved."
outputs <- rbind(outputs, hout)
f <- cod_f_states(fit, id, model_url)
outputs <- rbind(outputs, f)
# The 2026 age-0 N state is not reported; it is not inferred from adjacent years.
a <- blank("assumptions.csv", 6); a$component <- rep("assessment",6)
a$setting <- c("model_family","assessment_interpretation","commercial_data_weighting","survey_sampling_time","F_summary_label","native_likelihood_settings")
a$value <- c("SAM WBCod2026", "Category 3; relative SSB and recruitment trends and harvest rate due to uncertain mortality", "Native catch weights 1 through 2019 and 0.1 in 2020-2025", "BITS Q4 0.8477816, BITS Q1 0.1653494, FEJUCS 0.85", "Fbar ages 3-5 matches SAM despite the Zbar caption in Table 2.3.23", "Lognormal observations. BITS Q1 AR correlation, other fleets independent.")
a$source_reference <- paste0(source_url,"; section 2.3.5"); a$notes <- "Reported by WGBFAS 2026. F is unreliable for advice."
a$source_reference[c(3,4,6)] <- model_url
a$notes[c(3,4,6)] <- c("fit$data$weight for residual catch.",
  "fit$data$sampleTimes in fractions of a year.",
  "fit$conf$obsLikelihoodFlag and obsCorStruct. Native BITS data include 30 finite observations before the reported 2001 start.")
assessment <- blank("assessments.csv",1); assessment$stock_id <- "ck_ices_wgbfas_morhua_bs"
assessment$assessment_year <- 2026; assessment$terminal_year <- 2025; assessment$estimate_terminal_year <- 2026
assessment$assessment_type <- "assessment_update"; assessment$model_family <- "SAM"; assessment$model_version <- "WBCod2026"
assessment$is_current <- TRUE; assessment$is_applied <- FALSE; assessment$framework_year <- 2019
assessment$assessment_url <- source_url; assessment$framework_url <- "https://doi.org/10.17895/ices.pub.4984"
assessment$model_url <- "https://stockassessment.org/datadisk/stockassessment/userdirs/user3/WBCod2026/"
assessment$assumptions_status <- "partial"; assessment$inputs_status <- "partial"; assessment$outputs_status <- "partial"
assessment$notes <- "2026 WGBFAS SAM update, category 3 and relative trends only due to uncertain mortality. Observations and biology follow WBCod2026. Published zeros missing from the fit remain missing. N, SSB, recruitment, total biomass and Fbar are rounded. Tables 2.3.23 and 2.3.25 match fishing mortality despite the captions. Its F estimates are unreliable for advice. Advice application is not established."
if (Sys.getenv("TAM_SOURCE_DRY_RUN") == "1") {
  cat("Verified",nrow(inputs),"input and",nrow(outputs),"output rows.\n")
} else {
  rewrite <- function(file, new_rows, ids) {
    path <- file.path(db,file)
    lines <- readLines(path,warn=FALSE,encoding="UTF-8")
    remove <- Reduce(`|`,lapply(ids,function(key) startsWith(lines,paste0('"',key,'","'))))
    lines <- lines[!remove & nzchar(lines)]
    tmp <- tempfile(tmpdir=db); on.exit(unlink(tmp),add=TRUE)
    write.table(new_rows,tmp,sep=",",row.names=FALSE,col.names=FALSE,na="",qmethod="double",fileEncoding="UTF-8")
    added <- readLines(tmp,warn=FALSE,encoding="UTF-8")
    writeLines(c(lines,added),path,useBytes=TRUE)
  }
  assessments <- read.csv(file.path(db,"assessments.csv"),colClasses="character",check.names=FALSE)
  stopifnot(any(assessments$assessment_id==old_id))
  assessments$is_current[assessments$assessment_id==old_id] <- "FALSE"
  assessment$is_current <- "TRUE"
  assessment <- rbind(assessments[assessments$assessment_id %in% c(id,old_id),,drop=FALSE],assessment)
  assessment <- assessment[!duplicated(assessment$assessment_id,fromLast=TRUE),,drop=FALSE]
  rewrite("assessments.csv",assessment,c(id,old_id))
  rewrite("assumptions.csv",a,id)
  rewrite("inputs.csv",inputs,id)
  rewrite("outputs.csv",outputs,id)
  cat("Imported",nrow(inputs),"inputs and",nrow(outputs),"outputs.\n")
}

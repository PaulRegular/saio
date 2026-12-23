root <- "."
read_small <- function(path) read.csv(path, stringsAsFactors = FALSE,
  na.strings = c("", "NA"), check.names = FALSE)
source("R/stream_tables.R")
read_selected <- function(path, columns) {
  table <- tools::file_path_sans_ext(basename(path))
  x <- .saio_read_table(path, table, c(historical_id, monitoring_id), "assessment_id")
  x[columns]
}
stock_id <- "nafo_american_plaice_3lno"
historical_id <- "nafo_american_plaice_3lno_2021"
monitoring_id <- "nafo_american_plaice_3lno_2026_monitoring"
stocks <- read_small("database/stocks.csv")
assessments <- read_small("database/assessments.csv")
assumptions <- read_selected("database/assumptions.csv", c("assessment_id", "setting", "value"))
inputs <- read_selected("database/inputs.csv", c("assessment_id", "type", "measure", "basis", "year", "age", "value", "unit", "survey", "season", "sampling_time", "transformation", "source_type", "source_reference", "notes"))
outputs <- read_selected("database/outputs.csv", c("assessment_id", "type", "measure", "year", "age", "age_group", "value", "se", "lwr", "upr", "unit", "source_type", "source_reference", "notes"))
candidates <- read_small("database/candidates.csv")
s <- stocks[stocks$stock_id == stock_id, , drop=FALSE]
a_hist <- assessments[assessments$assessment_id == historical_id, , drop=FALSE]
a_mon <- assessments[assessments$assessment_id == monitoring_id, , drop=FALSE]
i_hist <- inputs[inputs$assessment_id == historical_id, , drop=FALSE]
i_mon <- inputs[inputs$assessment_id == monitoring_id, , drop=FALSE]
o_hist <- outputs[outputs$assessment_id == historical_id, , drop=FALSE]
o_mon <- outputs[outputs$assessment_id == monitoring_id, , drop=FALSE]
as_hist <- assumptions[assumptions$assessment_id == historical_id, , drop=FALSE]
as_mon <- assumptions[assumptions$assessment_id == monitoring_id, , drop=FALSE]
c <- candidates[candidates$candidate_id == "NAFO:american_plaice.3LNO", , drop=FALSE]

val <- function(x, type, measure, year, age=NA_integer_, survey=NULL, basis=NULL) {
  take <- x$type == type & x$measure == measure & as.integer(x$year) == year
  if (!is.na(age)) take <- take & as.numeric(x$age) == age
  if (!is.null(survey)) take <- take & x$survey == survey
  if (!is.null(basis) && "basis" %in% names(x)) take <- take & x$basis == basis
  stopifnot(sum(take, na.rm=TRUE) == 1L)
  as.numeric(x$value[take])
}
stopifnot(nrow(s)==1L, s$authority=="NAFO", s$authority_stock_id=="american_plaice.3LNO",
  s$scientific_name=="Hippoglossoides platessoides", s$ocean=="Northwest Atlantic",
  nrow(a_hist)==1L, a_hist$assessment_year==2021L, a_hist$terminal_year==2020L,
  a_hist$estimate_terminal_year==2021L, a_hist$model_family=="ADAPT", !a_hist$is_current,
  a_hist$inputs_status=="complete", a_hist$outputs_status=="partial",
  nrow(a_mon)==1L, a_mon$assessment_year==2026L, a_mon$terminal_year==2025L,
  a_mon$assessment_type=="interim_monitoring", a_mon$is_current,
  a_mon$outputs_status=="not_applicable", nrow(as_hist)==6L, nrow(as_mon)==3L,
  nrow(i_hist)==3580L, sum(i_hist$type=="catch" & i_hist$measure=="numbers_at_age")==671L,
  sum(i_hist$type=="weight" & i_hist$measure=="weight_at_age")==682L,
  sum(i_hist$type=="maturity" & i_hist$measure=="maturity_at_age")==726L,
  sum(i_hist$type=="index" & i_hist$measure=="numbers_at_age")==830L,
  sum(i_hist$type=="M" & i_hist$measure=="natural_mortality_at_age")==671L,
  val(i_hist,"catch","numbers_at_age",1960L,5L)==44.7,
  val(i_hist,"catch","numbers_at_age",2020L,15L)==5.1,
  val(i_hist,"weight","weight_at_age",1960L,5L)==0.227,
  val(i_hist,"weight","weight_at_age",2021L,15L)==1.171,
  val(i_hist,"maturity","maturity_at_age",1960L,5L)==0,
  val(i_hist,"index","numbers_at_age",1990L,5L,"Canadian autumn RV bottom-trawl survey")==853.098,
  val(i_hist,"index","numbers_at_age",1985L,5L,"Canadian spring RV bottom-trawl survey")==263.811,
  val(i_hist,"index","numbers_at_age",1998L,5L,"EU-Spain Divisions 3NO spring bottom-trawl survey")==8.58,
  val(i_hist,"M","natural_mortality_at_age",1989L,5L)==0.53,
  val(i_hist,"M","natural_mortality_at_age",1997L,15L)==0.2,
  all(is.na(i_hist$sampling_time)), nrow(i_mon)==34L,
  sum(i_mon$type=="catch" & i_mon$measure=="total_biomass")==9L,
  val(i_mon,"index","total_biomass",2025L,survey="EU-Spain spring bottom-trawl survey, NAFO Divisions 3NO")==35664,
  val(i_mon,"index","index_sd",2025L,survey="EU-Spain spring bottom-trawl survey, NAFO Divisions 3NO",basis="biomass")==6700,
  val(i_mon,"index","total_numbers",2025L,survey="EU-Spain spring bottom-trawl survey, NAFO Divisions 3NO")==142349,
  val(i_mon,"index","index_sd",2025L,survey="EU-Spain spring bottom-trawl survey, NAFO Divisions 3NO",basis="numbers")==17608,
  val(i_mon,"index","total_biomass",2025L,survey="EU-Spain bottom-trawl survey, NAFO Division 3L")==11459,
  val(i_mon,"catch","total_biomass",2024L)==0.376,
  val(i_mon,"catch","total_biomass",2025L)==0.574,
  all(grepl("Converted the text value in tonnes to 1000 tonnes", i_mon$transformation[i_mon$type=="catch" & as.integer(i_mon$year) %in% 2024:2025], fixed=TRUE)),
  grepl("376 t and 574 t", paste(readLines("data-raw/source_reviews/nafo_american_plaice_3lno.md"), collapse="\n"), fixed=TRUE),
  !any(i_mon$measure=="index_sd" & i_mon$survey=="EU-Spain bottom-trawl survey, NAFO Division 3L"),
  nrow(o_hist)==254L, nrow(o_mon)==0L,
  val(o_hist,"population","survivors_at_age",2021L,6L)==19166.465,
  o_hist$se[o_hist$measure=="survivors_at_age" & as.numeric(o_hist$age)==6L]==15276.083,
  any(grepl("no directed fishing", as_mon$value, ignore.case=TRUE)),
  grepl("No numeric zero-catch output is inferred", a_mon$notes, fixed=TRUE),
  nrow(c)==1L, c$matched_stock_id==stock_id, c$match_status=="matched",
  c$import_status=="partial", c$inventory_assessment_year==2026L)
manifest <- read_small("data-raw/provenance/nafo_american_plaice_3lno/sources.csv")
stopifnot(nrow(manifest)==9L, all(nchar(manifest$sha256)==64L),
          manifest$sha256[manifest$file == "scr21-025.pdf"] ==
            "546AD6C25490E3FCAD60D6E214870146D381D525030D562BFF35FC583538E196")

fig <- o_hist[o_hist$source_type == "digitized", ]
years <- 1960:2020
annual <- function(metric, unit, first, group = NULL) {
  x <- fig[fig$measure == metric, ]
  x <- x[order(x$year), ]
  stopifnot(identical(x$year, years), all(x$unit == unit),
            all(grepl("21/035 Figure (19|20)", x$source_reference[x$year < first])),
            all(grepl("21/025 Figure 3.*solid black BASE", x$source_reference[x$year >= first])))
  if (!is.null(group)) stopifnot(all(x$age_group == group))
  x$value
}
ssb <- annual("SSB", "kt", 1995)
fbar <- annual("Fbar", "per year", 1997, "9-14")
recruits <- annual("recruitment", "million fish", 1993)
total <- annual("total_numbers", "million fish", 1995, "5+")
stopifnot(nrow(fig) == 244L, all(is.na(fig[c("se", "lwr", "upr")])),
          all(grepl("Digitized fields: value", fig$notes)),
          all(fig$age[fig$measure == "recruitment"] == 5L),
          all(ssb[c(1, 8, 61)] == c(125.4, 236.3, 8.8)),
          all(fbar[c(1, 34, 61)] == c(0.097, 1.358, 0.116)),
          all(recruits[c(1, 61)] == c(299.8, 15.8)),
          all(total[c(1, 61)] == c(1079, 50)))

# Independently check the plotted units and the selected curve against
# the backward catch equation using the rounded tables in SCR 21/035.
surface <- function(type) {
  x <- i_hist[i_hist$type == type & i_hist$year %in% years, ]
  stopifnot(nrow(x) == 671L, !anyDuplicated(x[c("year", "age")]))
  matrix(x$value[order(x$year, x$age)], ncol = 11L, byrow = TRUE)
}
catch <- surface("catch")
m <- surface("M")
survivors <- subset(o_hist, measure == "survivors_at_age")
# Table 29 estimates less the bias column, in thousands.
next_n <- survivors$value[match(6:15, survivors$age)] -
  c(6103.27, 649.34, 404.31, 171.85, 65.67, 42.48, 35.52, 30.21, 18.25, 13.88)
N <- F_at_age <- matrix(NA_real_, nrow(catch), ncol(catch))
for (j in rev(seq_along(years))) {
  removals <- catch[j, 1:10]
  removals[10] <- sum(catch[j, 10:11])
  f <- vapply(1:10, function(k) {
    expected <- function(rate) {
      z <- rate + m[j, k]
      next_n[k] * expm1(z) * rate / z - removals[k]
    }
    uniroot(expected, c(0, 10), tol = 1e-8)$root
  }, numeric(1))
  # Equal F and M at ages 14 and 15+ imply a common catch fraction.
  F_at_age[j, ] <- f[c(1:10, 10)]
  N[j, 1:10] <- next_n * exp(f + m[j, 1:10])
  N[j, 10:11] <- N[j, 10] * catch[j, 10:11] / removals[10]
  next_n <- N[j, 2:11]
}
stopifnot(max(abs(rowSums(N * surface("weight") * surface("maturity")) / 1000 - ssb)) < 1.6,
          max(abs(rowMeans(F_at_age[, 5:10]) - fbar)) < 0.015,
          max(abs(N[, 1] / 1000 - recruits)) < 1.2,
          max(abs(rowSums(N) / 1000 - total)) < 3.5)



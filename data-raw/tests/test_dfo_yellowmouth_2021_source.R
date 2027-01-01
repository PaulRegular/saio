source("data-raw/scripts/shared/candidate_reports.R", local = TRUE)

root <- "."
source("data-raw/scripts/shared/read_curation_database.R")
tables <- .saio_local_tables("database")
read_table <- function(name) {
  if (name == "stocks") return(tables$read(name, "dfo_yellowmouth_bc", "stock_id"))
  tables$read(name, "dfo_yellowmouth_2021", "assessment_id")
}

stock <- subset(read_table("stocks"), stock_id == "dfo_yellowmouth_bc")
assessment <- subset(read_table("assessments"),
  assessment_id == "dfo_yellowmouth_2021")
inputs <- subset(read_table("inputs"),
  assessment_id == "dfo_yellowmouth_2021")
assumptions <- subset(read_table("assumptions"),
  assessment_id == "dfo_yellowmouth_2021")
outputs <- subset(read_table("outputs"),
  assessment_id == "dfo_yellowmouth_2021")
candidates <- utils::read.csv(file.path(root, "database/candidates.csv"),
  stringsAsFactors = FALSE, check.names = FALSE)
candidate <- subset(candidates,
  candidate_unit_id == "dfo_yellowmouth_bc")
units <- candidate_units()
unit <- subset(units, matched_stock_id == "dfo_yellowmouth_bc")
review <- paste(readLines(file.path(root, "data-raw/source_reviews", "dfo_yellowmouth_bc.md"), warn = FALSE), collapse = " ")

catch <- subset(inputs, type == "catch" & measure == "total_biomass")
survey_index <- subset(inputs, type == "index" & measure == "total_biomass")
survey_cv <- subset(inputs, type == "index" & measure == "biomass_index_cv")
cpue <- subset(inputs, type == "index" & measure == "relative_abundance_index")
cpue_se <- subset(inputs, type == "index" & measure == "index_sd")
maturity <- subset(inputs, type == "maturity" & measure == "maturity_at_age")
fixed_m <- subset(assumptions, setting %in% paste0("fixed_M_", c("R77", "R71", "R75", "R72", "R76")))
biology <- subset(assumptions, component == "biology")

expected_survey_years <- list(
  "Goose Island Gully historical trawl survey" = c(1967, 1969, 1971, 1973, 1976, 1977, 1984, 1994),
  "Queen Charlotte Sound synoptic trawl survey" = c(2003, 2004, 2005, 2007, 2009, 2011, 2013, 2015, 2017, 2019),
  "West Coast Vancouver Island synoptic trawl survey" = c(2004, 2006, 2008, 2010, 2012, 2014, 2016, 2018),
  "West Coast Haida Gwaii synoptic trawl survey" = c(2006, 2007, 2008, 2010, 2012, 2016, 2018, 2020)
)

stopifnot(
  nrow(stock) == 1L,
  stock$scientific_name == "Sebastes reedi",
  stock$area == "PMFC areas 3CD and 5ABCDE; excludes 4B",
  stock$ocean == "Northeast Pacific",
  nrow(assessment) == 1L,
  assessment$is_current,
  assessment$is_applied,
  assessment$assessment_year == 2021L,
  assessment$terminal_year == 2021L,
  assessment$estimate_terminal_year == 2022L,
  assessment$model_version == "3.30.17.01; composite base case",
  assessment$inputs_status == "partial",
  assessment$outputs_status == "partial",
  nrow(catch) == 87L,
  identical(sort(as.integer(catch$year)), 1935:2021),
  catch$value[catch$year == 1935] == 2.677762978,
  catch$value[catch$year == 2020] == 1056.94894,
  catch$value[catch$year == 2021] == 1056.94894,
  catch$source_type[catch$year == 2021] == "native_model",
  !any(catch$value == 298),
  nrow(survey_index) == 34L,
  nrow(survey_cv) == 34L,
  nrow(cpue) == 25L,
  nrow(cpue_se) == 25L,
  nrow(maturity) == 60L,
  identical(sort(as.integer(maturity$age)), 1:60),
  all(maturity$value[maturity$age <= 4] == 0),
  identical(as.numeric(maturity$value[maturity$age %in% 5:16]), c(
    .0549, .0880, .1352, .1994, .2819, .3822,
    .4970, .6198, .7414, .8505, .9357, .9873
  )),
  all(maturity$value[maturity$age >= 17] == 1),
  all(maturity$sex == "female"),
  all(abs(survey_index$sampling_time - 5/12) < 1e-12),
  all(cpue$sampling_time == .5),
  all(vapply(names(expected_survey_years), function(survey) {
    identical(sort(as.integer(survey_index$year[survey_index$survey == survey])),
      as.integer(expected_survey_years[[survey]]))
  }, logical(1))),
  !1997 %in% survey_index$year[survey_index$survey ==
    "West Coast Haida Gwaii synoptic trawl survey"],
  cpue$value[cpue$year == 1996] == 1.553,
  cpue$value[cpue$year == 2020] == 1.1126,
  abs(exp(mean(log(cpue$value))) - 1) < .002,
  cpue_se$value[cpue_se$year == 1996] == .0903,
  cpue_se$value[cpue_se$year == 2020] == .0785,
  nrow(fixed_m) == 5L,
  identical(fixed_m$setting, paste0("fixed_M_", c("R77", "R71", "R75", "R72", "R76"))),
  identical(as.numeric(fixed_m$value), c(.04, .045, .05, .055, .06)),
  all(fixed_m$sex == "both"),
  all(c("length_weight_log_a", "length_weight_exponent_b",
    "growth_Linf_cm", "growth_rate_per_year", "growth_t0_years") %in%
      biology$setting),
  nrow(outputs) == 183L,
  outputs$value[outputs$measure == "spawning_biomass" &
      outputs$year == 2022] == 18001,
  outputs$lwr[outputs$measure == "spawning_biomass" &
      outputs$year == 2022] == 10070,
  outputs$upr[outputs$measure == "spawning_biomass" &
      outputs$year == 2022] == 42533,
  is.na(outputs$se[outputs$measure == "spawning_biomass" &
      outputs$year == 2022]),
  outputs$value[outputs$measure == "Bmsy"] == 7656,
  all(grepl("central 90%", outputs$notes)),
  !any(outputs$measure %in% c("numbers_at_age", "fishing_mortality_at_age")),
  nrow(candidate) == 1L,
  candidate$matched_stock_id == "dfo_yellowmouth_bc",
  candidate$import_status == "partial",
  grepl("28 complete joint-sex age compositions", candidate$catch_age_evidence),
  grepl("25 complete joint-sex age compositions", candidate$survey_age_evidence),
  nrow(unit) == 1L,
  unit$matched_stock_id == "dfo_yellowmouth_bc",
  unit$import_status == "partial",
  grepl("midyear timing", review, fixed = TRUE),
  grepl("53 panels", review, fixed = TRUE),
  grepl("treating the survey compositions as age-specific abundance indices", review, fixed = TRUE),
  grepl("N-at-age and instantaneous F-at-age", review, fixed = TRUE)
)

bars <- subset(inputs, measure == "proportion_at_age")
ssb <- subset(outputs, measure == "SSB")
recruits <- subset(outputs, measure == "recruitment")
panels <- split(bars, bars$observation_id)
mass <- vapply(panels, function(x) sum(x$value), numeric(1))
mean_age <- vapply(panels, function(x) weighted.mean(x$age, x$value), numeric(1))
# Compare the supplied joint-sex means against the green markers in Figure F.14.
check_means <- function(name, years, observed, tolerance) {
  ids <- paste(name, years)
  stopifnot(setequal(ids, names(panels)[startsWith(names(panels), paste0(name, " "))]),
            all(abs(mean_age[ids] - observed) < tolerance))
}
check_means("Trawl+", c(1979:1980, 1990:1996, 1998:2003, 2005, 2007, 2009:2019),
  c(20.82,19.36,27.83,16.07,17.41,21.20,16.44,16.89,17.79,21.70,20.41,29.78,
    25.28,23.18,27.68,25.96,28.68,25.51,30.45,33.67,25.81,27.83,17.26,22.85,
    15.17,18.01,26.63,19.91), .65)
check_means("Queen Charlotte Sound synoptic trawl survey", seq(2003, 2019, 2),
  c(30.57,34.88,30.26,25.22,29.78,20.23,8.25,22.76,13.03), 1)
check_means("West Coast Vancouver Island synoptic trawl survey", c(1996, 2006, 2010, 2012),
  c(11.09,20.64,36.04,27.86), .25)
check_means("West Coast Haida Gwaii synoptic trawl survey",
  c(1997, 2006:2008, 2010, 2012, 2014, 2016, 2018),
  c(28.91,31.01,38.45,38.29,34.41,31.01,29.07,20.99,30.36), .55)
check_means("Goose Island Gully historical trawl survey", c(1979, 1994, 1995),
  c(17.49,21.33,16.79), .3)

# All 53 panels share one denominator per year and fleet.
weights <- subset(assumptions, startsWith(setting, "Trawl_Nsamp_multiplier_"))
ae <- subset(inputs, measure %in% c("age_error_mean_age","ageing_error_sd"))
sd <- subset(inputs, measure == "log_index_sd")
cse <- subset(inputs, measure == "catch_se")
stopifnot(nrow(inputs) == 6893L, nrow(bars) == 6360L, length(panels) == 53L,
  all(bars$source_type == "native_model"), all(bars$age_error == 2L),
  all(bars$partition == 0), all(bars$sample_size %in% 2:19),
  !anyDuplicated(bars[c("observation_id","sex","age")]),
  all(vapply(panels, function(x) nrow(x) == 120L &&
    length(unique(x$sample_size)) == 1L && sum(x$sex == "female") == 60L &&
    sum(x$sex == "male") == 60L && setequal(x$age, 1:60), logical(1))),
  all(bars$value >= 0), any(bars$value == 0), all(bars$unit == "proportion"),
  all(bars$sampling_time[bars$type == "catch"] == .5),
  all(abs(bars$sampling_time[bars$type == "index"] - 5/12) < 1e-12), max(abs(mass - 1)) < 2e-8,
  sum(bars$type == "catch") == 28L * 120L, sum(bars$type == "index") == 25L * 120L,
  nrow(ae) == 122L, all(ae$age_error == 2L), all(ae$value > 0),
  all(ae$value[ae$measure == "age_error_mean_age"] == ae$age[ae$measure == "age_error_mean_age"] + .5),
  nrow(cse) == 87L, all(cse$value == .01), nrow(sd) == 59L, all(sd$value > 0),
  all(is.na(sd$age_error)), all(is.na(cpue$age_error)),
  nrow(weights) == 5L, all(as.numeric(weights$value) > 6),
  abs(as.numeric(weights$value[weights$setting == "Trawl_Nsamp_multiplier_R75"]) - 6.32192058650875) < 1e-12,
  abs(bars$value[bars$observation_id == "Trawl+ 1993" & bars$sex == "female" &
    bars$age == 11] - .104321543) < 1e-9)
# Re-read the pin when available. Compare independent native file positions
# to the stored observations. Use fleet, year, sex and age instead of row order.
cache <- "source_cache/dfo_yellowmouth/dfo_yellowmouth_2021"
if (dir.exists(file.path(cache, "native"))) {
  man <- utils::read.csv("data-raw/provenance/dfo_yellowmouth/sources.csv")
  man <- man[startsWith(man$file, "native/"), ]
  stopifnot(nrow(man) == 21L)
  for (k in seq_len(nrow(man))) {
    f <- file.path(cache, man$file[k])
    stopifnot(file.size(f) == man$bytes[k],
      digest::digest(readBin(f, "raw", man$bytes[k]), algo = "sha256", serialize = FALSE) ==
        tolower(man$sha256[k]))
  }
  files <- file.path(cache, man$file[grepl("/data[.]", man$file)])
  stopifnot(length(files) == 5L)
  raw <- readLines(files[1], warn = FALSE)
  read_block <- function(i) as.matrix(utils::read.table(text = raw[i], comment.char = "#"))
  for (f in files) stopifnot(identical(raw, readLines(f, warn = FALSE)))
  stopifnot(all(read_block(14:17) == c(1,12,2,1)),
    all(as.numeric(read_block(32:36)[,2]) == c(-1,1,1,1,1)))
  ag <- read_block(288:340)
  idx <- read_block(160:218)
  fish <- read_block(57:143)
  per_fleet <- c("Trawl+", names(expected_survey_years)[c(2,3,4,1)])
  col <- bars$age + 9L + 60L * (bars$sex == "male")
  row <- match(bars$observation_id, paste(per_fleet[ag[,3]], ag[,1]))
  stopifnot(all(ag[cbind(row, col)] == bars$value), all(ag[row,9] == bars$sample_size),
    all(ag[row,2] == 6), all(ag[row,6] == bars$age_error), all(ag[row,5] == bars$partition),
    all(catch$value == fish[match(catch$year, fish[,1]),4]),
    all(cse$value == fish[match(cse$year, fish[,1]),5]))
  for (d in list(cpue,survey_index,sd)) {
    fleet <- ifelse(d$survey == "Commercial bottom-trawl CPUE", 1L, match(d$survey, per_fleet))
    j <- match(paste(fleet, d$year), paste(idx[,3], idx[,1]))
    stopifnot(max(abs(d$sampling_time - ifelse(fleet == 1L, .5, (idx[j,2]-1)/12))) < 1e-12,
      max(abs(d$value - idx[j, if (all(d$measure == "log_index_sd")) 5L else 4L])) < 1e-12)
  }
  stopifnot(all(ae$value == read_block(260:261)[cbind(1L + (ae$measure == "ageing_error_sd"), ae$age + 1L)]))
  for (k in seq_len(nrow(weights))) {
    run <- sub("^.*_R", "", weights$setting[k])
    ctl <- readLines(file.path(cache, sprintf("native/R%s/%s.01/control.%s.01.ss", run, run, run)))
    stopifnot(sum(grepl("^1 #_f_method ", ctl)) == 1L)
    w <- utils::read.table(text = grep("^5 [1-5] .*#_vadj_af_mn_", ctl, value = TRUE))
    stopifnot(nrow(w) == 5L, abs(w[1,3] - as.numeric(weights$value[k])) < 1e-12, all(w[2:5,3] == .25))
  }
}
stopifnot(
  setequal(ssb$year, 1935:2021), all(ssb$sex == "female"), all(ssb$unit == "t"),
  ssb$value[ssb$year == 1935] == 26385, all(ssb$source_type[ssb$year != 1935] == "digitized"),
  all(ssb$lwr < ssb$value & ssb$value < ssb$upr), all(is.na(ssb$se)),
  setequal(recruits$year, setdiff(1935:2022, c(1992:1995, 1998))),
  all(recruits$source_type == "digitized"), all(recruits$age == 0),
  all(recruits$sex == "combined"), all(recruits$unit == "thousand fish"),
  all(recruits$lwr < recruits$value & recruits$value < recruits$upr), all(is.na(recruits$se)),
  setequal(recruits$year[order(-recruits$value)[1:4]], c(1952,1962,1982,2006))
)

cat("DFO Yellowmouth Rockfish 2021 source import checks passed.\n")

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
  catch$value[catch$year == 1935] == 2.68,
  catch$value[catch$year == 2020] == 1057,
  catch$value[catch$year == 2021] == 1057,
  catch$source_type[catch$year == 2021] == "reconstructed_source_input",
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
  all(survey_index$sampling_time == .5),
  all(cpue$sampling_time == .5),
  all(vapply(names(expected_survey_years), function(survey) {
    identical(sort(as.integer(survey_index$year[survey_index$survey == survey])),
      as.integer(expected_survey_years[[survey]]))
  }, logical(1))),
  !1997 %in% survey_index$year[survey_index$survey ==
    "West Coast Haida Gwaii synoptic trawl survey"],
  cpue$value[cpue$year == 1996] == 1.553,
  cpue$value[cpue$year == 2020] == 1.113,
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
  grepl("28 partial joint-sex age compositions", candidate$catch_age_evidence),
  grepl("25 partial joint-sex age compositions", candidate$survey_age_evidence),
  nrow(unit) == 1L,
  unit$matched_stock_id == "dfo_yellowmouth_bc",
  unit$import_status == "partial",
  grepl("midyear timing", review, fixed = TRUE),
  grepl("which CV series was supplied", review, fixed = TRUE),
  grepl("treating the survey compositions as age-specific abundance indices", review, fixed = TRUE),
  grepl("N-at-age and instantaneous F-at-age", review, fixed = TRUE)
)

bars <- subset(inputs, measure == "proportion_at_age")
ssb <- subset(outputs, measure == "SSB")
recruits <- subset(outputs, measure == "recruitment")
panels <- split(bars, bars$observation_id)
mass <- vapply(panels, function(x) sum(x$value), numeric(1))
mean_age <- vapply(panels, function(x) weighted.mean(x$age, x$value), numeric(1))
# Green markers in Figure F.14. Compare means over readable bars to the
# full samples. The gaps are largest where the frame clips male bars.
check_means <- function(name, years, observed, tolerance) {
  ids <- paste(name, years)
  stopifnot(setequal(ids, names(panels)[startsWith(names(panels), paste0(name, " "))]),
            all(abs(mean_age[ids] - observed) < tolerance))
}
check_means("Trawl+", c(1979:1980, 1990:1996, 1998:2003, 2005, 2007, 2009:2019),
  c(20.82,19.36,27.83,16.07,17.41,21.20,16.44,16.89,17.79,21.70,20.41,29.78,
    25.28,23.18,27.68,25.96,28.68,25.51,30.45,33.67,25.81,27.83,17.26,22.85,
    15.17,18.01,26.63,19.91), 1.8)
check_means("Queen Charlotte Sound synoptic trawl survey", seq(2003, 2019, 2),
  c(30.57,34.88,30.26,25.22,29.78,20.23,8.25,22.76,13.03), 1)
check_means("West Coast Vancouver Island synoptic trawl survey", c(1996, 2006, 2010, 2012),
  c(11.09,20.64,36.04,27.86), .2)
check_means("West Coast Haida Gwaii synoptic trawl survey",
  c(1997, 2006:2008, 2010, 2012, 2014, 2016, 2018),
  c(28.91,31.01,38.45,38.29,34.41,31.01,29.07,20.99,30.36), 1.7)
check_means("Goose Island Gully historical trawl survey", c(1979, 1994, 1995),
  c(17.49,21.33,16.79), 2.9)

# Confirm the observed bars clear the zero line on each figure's native scale.
figure <- sub(".*Figure (F[.][0-9]+),.*", "\\1", bars$source_reference)
pixels <- c(F.3 = 989, F.5 = 1930, F.7 = 2640, F.9 = 2274, F.11 = 2427)
gig <- panels[["Goose Island Gully historical trawl survey 1979"]]
stopifnot(
  nrow(bars) == 2867L, length(panels) == 53L,
  all(table(factor(figure, levels = names(pixels))) == c(1404, 545, 178, 596, 144)),
  all(bars$value * pixels[figure] >= 2),
  !any(gig$age <= 8), gig$value[gig$age == 9 & gig$sex == "female"] == .008,
  all(bars$value > 0), all(bars$unit == "proportion"), all(bars$sampling_time == .5),
  all(bars$age %in% 1:60), all(bars$basis == "proportion_numbers"),
  !anyDuplicated(bars[c("observation_id","sex","age")]),
  all(bars$source_type == "digitized"), all(grepl("observed bars", bars$source_reference)),
  all(vapply(panels, function(x) setequal(x$sex, c("female", "male")), logical(1))),
  all(grepl("Incomplete panel", bars$notes)),
  all(vapply(panels, function(x)
    all(grepl(sprintf("Panel sum %.4f without rescaling", sum(x$value)), x$notes, fixed = TRUE)), logical(1))),
  all(round(range(mass), 4) == c(.7496, 1.0047)),
  setequal(names(mass[mass < .9]), c("Trawl+ 1993", "Trawl+ 2002", "Trawl+ 2017",
    "Queen Charlotte Sound synoptic trawl survey 2015",
    "West Coast Haida Gwaii synoptic trawl survey 2016", "Goose Island Gully historical trawl survey 1994")),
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

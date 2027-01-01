source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables(Sys.getenv("SAIO_TEST_DATABASE", "database"))$read
id <- "mpi_snapper_sna8_2024"
stock <- read("stocks", "mpi_snapper_sna8", "stock_id")
assessment <- read("assessments", id, "assessment_id")
assumptions <- read("assumptions", id, "assessment_id")
inputs <- read("inputs", id, "assessment_id")
outputs <- read("outputs", id, "assessment_id")

catch <- subset(inputs, type == "catch" & measure == "total_biomass")
cpue <- subset(inputs, type == "index" & measure == "relative_biomass_index")
survey <- subset(inputs, type == "index" & measure == "numbers_at_age")
age_comp <- subset(inputs, year == 2023 & type == "catch" & measure == "proportion_at_age")
age_cv <- subset(inputs, year == 2023 & type == "catch" & measure == "relative_standard_error")
weight <- subset(inputs, type == "weight" & measure == "weight_at_age")
weight_cv <- subset(inputs, type == "weight" & measure == "relative_standard_error")

stopifnot(
  nrow(stock) == 1L,
  stock$scientific_name == "Chrysophrys auratus",
  stock$common_name == "Snapper",
  stock$area == "SNA 8, west coast of New Zealand North Island",
  stock$ocean == "Southwest Pacific",
  nrow(assessment) == 1L,
  assessment$assessment_year == 2024L,
  assessment$terminal_year == 2024L,
  assessment$model_family == "Stock Synthesis",
  assessment$model_version == "3.30.22.00",
  assessment$inputs_status == "partial",
  assessment$outputs_status == "partial",
  nrow(assumptions) == 18L,
  any(assumptions$setting == "natural_mortality" & assumptions$value == "0.075 per year; fixed"),
  nrow(catch) == 470L,
  identical(sort(unique(as.integer(catch$year))), 1931:2024),
  length(unique(catch$fleet)) == 5L,
  all(catch$unit == "tonnes"),
  catch$value[catch$fleet == "Single trawl (BT)" & catch$year == 2024] == 1760,
  nrow(cpue) == 27L,
  identical(sort(as.integer(cpue$year)), 1997:2023),
  grepl("0.669-0.877", cpue$notes[cpue$year == 1997], fixed = TRUE),
  nrow(survey) == 36L,
  identical(sort(unique(as.integer(survey$year))),
    c(1990L, 1992L, 1995L, 1997L, 2000L, 2019L, 2020L, 2021L, 2023L)),
  identical(sort(unique(as.integer(survey$age))), 2:5),
  survey$value[survey$year == 1990 & survey$age == 2] == 50.1,
  all(survey$unit == "thousands of fish"),
  nrow(age_comp) == 30L,
  identical(sort(as.integer(age_comp$age)), 1:30),
  abs(sum(age_comp$value) - 1) < 1e-10,
  age_comp$value[age_comp$age == 30] == 0.0014,
  age_comp$sample_size[age_comp$age == 2] == 12,
  nrow(age_cv) == 30L,
  age_cv$value[age_cv$age == 2] == 0.41,
  nrow(weight) == 28L,
  weight$value[weight$age == 2] == 0.39,
  weight$value[weight$age == 30] == 5.34,
  all(weight$unit == "kg/fish"),
  nrow(weight_cv) == 28L,
  weight_cv$value[weight_cv$age == 30] == 0.17,
  nrow(outputs) == 5L,
  outputs$value[outputs$measure == "spawning_biomass"] == 49830,
  outputs$lwr[outputs$measure == "spawning_biomass"] == 39807,
  outputs$upr[outputs$measure == "spawning_biomass"] == 62665,
  outputs$value[outputs$measure == "fishing_mortality_ratio_to_target"] == 0.999,
  is.na(outputs$se[outputs$measure == "spawning_biomass"])
)

# Appendix 4. Independent column totals from Tables A6 and A7, including
# the tail that the model represents as 30+. No pooling in the database.
age <- subset(inputs, type == "catch" & year < 1980 & measure == "proportion_at_age")
cv <- subset(inputs, type == "catch" & year < 1980 & measure == "relative_standard_error")
key <- function(x) paste(x$observation_id, x$age)
stopifnot(nrow(inputs) == 1290L, nrow(age) == 390L, nrow(cv) == 247L,
          !anyDuplicated(key(age)), !anyDuplicated(key(cv)),
          all(key(cv) %in% key(age)), all(cv$unit == "ratio"),
          all(cv$basis == "relative_scale"), all(age$unit == "proportion"),
          all(age$year_basis == "model_year"), all(is.na(age$sample_size)),
          all(age$source_type == "official_table"), all(age$region == "SNA 8"),
          all(age$value >= 0), all(cv$value > 0))
expected <- read.table(text = "
gear year season total plus30 ncvs sumcv last prop cv
BT 1975 Spring 0.9999 0.0770 44 24.330 52 0.0002 1.240
BT 1976 Spring 0.9997 0.0449 32 23.351 42 0.0035 1.111
BPT 1975 Spring 1.0001 0.1034 43 21.421 57 0.0019 0.943
BPT 1976 Spring 1.0000 0.1046 41 18.710 54 0.0055 0.587
BPT 1978 Summer 1.0002 0.0797 39 22.470 47 0.0026 0.980
BPT 1979 Spring-summer 1.0001 0.0417 48 27.189 62 0.0002 1.049
", header = TRUE, stringsAsFactors = FALSE)
for (j in seq_len(nrow(expected))) {
  e <- expected[j, ]
  name <- paste("SNA8", e$gear, e$year, sep = "_")
  z <- age[age$observation_id == name, ]
  cjs <- cv[cv$observation_id == name, ]
  stopifnot(setequal(z$age, 1:65), nrow(cjs) == e$ncvs,
            all(z$season == e$season), all(z$year == e$year),
            all(z$fleet == if (e$gear == "BT") "Single trawl (BT)" else "Pair trawl (BPT)"),
            abs(sum(z$value) - e$total) < 1e-8,
            abs(sum(z$value[z$age >= 30]) - e$plus30) < 1e-8,
            abs(sum(cjs$value) - e$sumcv) < 1e-8,
            max(z$age[z$value > 0]) == e$last,
            z$value[z$age == e$last] == e$prop,
            e$last %in% cjs$age, cjs$value[cjs$age == e$last] == e$cv)
}
missing_cv <- setdiff(key(age)[age$value > 0], key(cv))
stopifnot(identical(missing_cv, "SNA8_BPT_1976 31"),
          age$value[key(age) == missing_cv] == 0.0053,
          age$value[key(age) == "SNA8_BT_1975 2"] == .0125,
          cv$value[key(cv) == "SNA8_BPT_1978 31"] == 1.235,
          age$value[key(age) == "SNA8_BPT_1979 5"] == .2272)

# Section 3.6 and Table 7 agree on 1990 and 2002, unlike one mention of 1994.
tag <- subset(inputs, type == "index" & survey == "SNA 8 tagging programme")
b <- subset(tag, measure == "total_biomass")
q <- subset(tag, measure == "biomass_index_cv")
stopifnot(nrow(tag) == 4L, all(is.na(tag$age)), all(is.na(tag$sampling_time)),
          all(b$year == c(1990, 2002)), identical(b$year, q$year),
          all(b$value == c(9505, 10442)), all(q$value == c(.18, .12)),
          all(b$unit == "tonnes"), all(q$unit == "ratio"),
          all(b$source_type == "official_document"), all(q$source_type == "official_table"),
          any(assumptions$setting == "tag_biomass_likelihood" &
                grepl("fixed catchability 1.0", assumptions$value, fixed = TRUE)))
cat("SNA 8 source coverage and reported values checks passed.\n")

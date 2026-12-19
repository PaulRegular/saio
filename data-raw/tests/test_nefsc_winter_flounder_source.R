source("data-raw/scripts/shared/read_curation_database.R")

database <- read_database("database", stock_id = "ck_nefsc_americanus_5z")
vpa <- read_assessment("nefsc_winter_flounder_gb_2022_vpa", database)
wham <- read_assessment("nefsc_winter_flounder_gb_2025_wham", database)

vpa_inputs <- vpa$inputs
vpa_index <- vpa_inputs[vpa_inputs$type == "index", , drop = FALSE]
vpa_outputs <- vpa$outputs
wham_inputs <- subset(wham$inputs, source_type == "official_table")

catch <- subset(vpa_inputs, type == "catch" & measure == "numbers_at_age")
stopifnot(
  identical(catch$value[catch$year == 1983 & catch$age == 1], 153.494),
  identical(catch$value[catch$year == 1982 & catch$age == 2], 1129.282)
)

# Check every year and age directly against the rows of the native VPA file.
native <- file.path("source_cache", "ck_nefsc_americanus_5z", "supporting_sources",
                    "2022_FLW_GB", "2022_WFL_GB_VPA.dat")
if (file.exists(native)) {
  lines <- readLines(native, warn = FALSE)
  start <- match("SURVEY FACTORS", lines)
  factors <- as.matrix(read.table(text = lines[start + seq_len(40L)]))
  stopifnot(identical(dim(factors), c(40L, 21L)), all(factors == 1))
  sections <- c(catch = "CATCH AT AGE", catch_weight = "WEIGHT AT AGE",
                weight = "BIOMASS", maturity = "MATURITY")
  for (type in names(sections)) {
    rows <- vpa_inputs[vpa_inputs$type == type & vpa_inputs$measure != "total_biomass", ]
    start <- match(sections[[type]], lines)
    values <- as.matrix(read.table(text = lines[start + seq_len(40L)]))
    cells <- cbind(match(rows$year, 1982:2021), match(rows$age, 1:7))
    stopifnot(
      identical(dim(values), c(40L, 7L)),
      nrow(cells) == 280L, !anyNA(cells), !anyDuplicated(cells),
      all(rows$value == values[cells])
    )
  }
}

stopifnot(
  nrow(vpa$stocks) == 1L,
  vpa$stocks$common_name == "Winter flounder",
  vpa$stocks$area == "Georges Bank (NAFO 5Z)",
  vpa$stocks$ocean == "Northwest Atlantic",
  vpa$assessment$is_current,
  !wham$assessment$is_current,
  wham$assessment$is_applied,
  vpa$assessment$terminal_year == 2021L,
  wham$assessment$terminal_year == 2024L,
  nrow(vpa_inputs[vpa_inputs$measure == "numbers_at_age" & vpa_inputs$type == "catch", ]) == 280L,
  nrow(vpa_inputs[vpa_inputs$measure == "weight_at_age" & vpa_inputs$type == "catch_weight", ]) == 280L,
  nrow(vpa_inputs[vpa_inputs$measure == "weight_at_age" & vpa_inputs$type == "weight", ]) == 280L,
  nrow(vpa_inputs[vpa_inputs$measure == "natural_mortality_at_age" & vpa_inputs$type == "M", ]) == 7L,
  nrow(vpa_inputs[vpa_inputs$measure == "maturity_at_age" & vpa_inputs$type == "maturity", ]) == 280L,
  nrow(vpa_index) == 840L,
  identical(as.integer(sort(unique(vpa_index$year))), 1982:2021),
  identical(as.integer(sort(unique(vpa_index$age))), 1:7),
  sum(vpa_index$value == 0) == 99L,
  all(vpa_index$sampling_time == 0),
  all(vpa_index$unit == "native survey index units"),
  identical(vpa$assumptions$value[vpa$assumptions$setting == "survey_weight_factors"],
    "1.0 for all 21 streams and all years"),
  !any(vpa_outputs$measure %in% c("numbers_at_age", "fishing_mortality_at_age")),
  any(vpa$assumptions$setting == "MFSPAWN"),
  nrow(wham_inputs[wham_inputs$measure == "total_biomass", ]) == 10L,
  identical(as.integer(sort(unique(wham_inputs$year))), 2015:2024),
  !any(wham_inputs$measure == "numbers_at_age")
)

cat("Georges Bank winter flounder source checks passed.\n")

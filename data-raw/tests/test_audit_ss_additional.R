# Run at the SAIO root. Check selected published cells independently of the
# importers, then compare terminal age schedules with the native SS3 reports.
source("data-raw/scripts/shared/read_curation_database.R")
ids <- c(
  "ices_cod_irish_sea_2026",
  "ices_herring_central_baltic_2026",
  "ices_horse_mackerel_9a_2024",
  "ices_sole_north_sea_2025",
  "ices_herring_gulf_bothnia_2026",
  "ices_anchovy_gulf_cadiz_2025",
  "dfo_yellowmouth_2021",
  "noaa_black_rockfish_oregon_2023",
  "noaa_west_coast_yelloweye_2025",
  "noaa_canary_rockfish_2023",
  "ices_seabass_8ab_2026",
  "noaa_pacific_coast_dover_sole_2021",
  "noaa_goa_rex_sole_2026",
  "iphc_pacific_halibut_2025",
  "noaa_chilipepper_2025"
)
tables <- .saio_local_tables("database")
inputs <- tables$read("inputs", ids, "assessment_id")
outputs <- tables$read("outputs", ids, "assessment_id")

# Report-only assessments. Check the full key so a missing row cannot pass.
cell <- function(rows, value, unit) {
  stopifnot(nrow(rows) == 1L, rows$unit == unit, rows$value == value)
}
check_report <- function(id, i, o) {
  switch(id,
    ices_cod_irish_sea_2026 = { # WGCSE 6.9, 6.10, 6.13 and 6.14
      cell(subset(i, type == "catch" & measure == "numbers_at_age" & year == 2025 & age == 2),
        15.9, "thousand_fish")
      cell(subset(i, type == "weight" & year == 2025 & age == 6), 10.432, "kg_per_fish")
      cell(subset(i, measure == "relative_biomass_index" & year == 2025),
        .116, "CPUE (reported unit not stated)")
      cell(subset(o, measure == "SSB" & year == 2025), 4068, "tonnes")
    },
    ices_herring_central_baltic_2026 = { # WGBFAS 4.2.5, 4.2.6, 4.2.9 and ensemble
      cell(subset(i, type == "catch" & year == 2025 & age == 8), 233601, "thousand fish")
      cell(subset(i, type == "weight" & year == 2025 & age == 8), .0553, "kg per fish")
      cell(subset(i, survey == "BIAS" & year == 2025 & age == 8), 250, "million fish")
      cell(subset(o, measure == "SSB" & year == 2025), 951517, "tonnes")
    },
    ices_horse_mackerel_9a_2024 = { # WGHANSA 5.2.4.1 and 5.4.1.2
      cell(subset(i, type == "catch" & year == 2023 & age == 11), 4036, "thousand fish")
      cell(subset(i, type == "catch" & year == 2023 & measure == "total_biomass"), 24766, "tonnes")
      cell(subset(o, measure == "SSB" & year == 2023), 487255, "tonnes")
    },
    ices_sole_north_sea_2025 = { # WGNSSK section 16 and SAG 21217
      cell(subset(i, type == "catch" & fleet == "Landings" & year == 2024 & age == 2),
        5870, "thousand fish")
      cell(subset(i, type == "weight" & year == 2024 & age == 10), .326, "kg per fish")
      cell(subset(o, measure == "numbers_at_age" & year == 2024 & age == 10), 5829, "thousand fish")
      cell(subset(o, measure == "SSB" & year == 2024), 61914, "tonnes")
    },
    ices_herring_gulf_bothnia_2026 = { # WGBFAS and SAG 22377
      cell(subset(i, measure == "numbers_at_age" & type == "catch" & year == 2025 & age == 15),
        2953, "thousand fish")
      cell(subset(i, type == "maturity" & year == 2025 & age == 2), .73, "proportion mature")
      cell(subset(o, measure == "SSB" & year == 2025), 603383, "tonnes")
    },
    ices_anchovy_gulf_cadiz_2025 = { # WGHANSA 4.4.3.2, 4.5.3 and SAG 21266
      cell(subset(i, type == "M" & age == 0), 2.97, "year^-1")
      cell(subset(i, type == "catch" & year == 2025 & measure == "total_biomass"), 6440, "tonnes")
      cell(subset(i, survey == "ECOCADIZ-RECLUTAS" & year == 2025 & age == 0), 20758, "tonnes")
      cell(subset(o, measure == "SSB" & year == 2025), 18730, "tonnes")
    },
    dfo_yellowmouth_2021 = { # DFO 2022/010, Table 2 and survey appendix
      cell(subset(i, type == "catch" & year == 2021), 1057, "t")
      cell(subset(i, survey == "West Coast Haida Gwaii synoptic trawl survey" &
        measure == "total_biomass" & year == 2020), 932.7, "t")
      cell(subset(o, measure == "spawning_biomass" & year == 2022), 18001, "t")
    },
    ices_seabass_8ab_2026 = { # WGBIE 11.2.4.3 and SAG 22538
      cell(subset(i, type == "M" & age == 0), .840918, "per year")
      cell(subset(i, measure == "discard_biomass" & year == 2025), 102.4, "tonnes")
      cell(subset(o, measure == "SSB" & year == 2025), 26792, "tonnes")
    },
    noaa_goa_rex_sole_2026 = { # SAFE Tables 9, 14, 31 and Appendix F
      cell(subset(i, type == "catch" & year == 2026), 1071, "t")
      cell(subset(i, region == "Eastern GOA" & measure == "total_biomass" & year == 2025), 33836, "t")
      cell(subset(o, measure == "numbers_at_age" & sex == "female" & region == "Western-Central GOA" &
        year == 2026 & age == 20), 4132, "source table units (scale not stated)")
      cell(subset(o, measure == "SSB" & year == 2026), 50879, "t")
    },
    iphc_pacific_halibut_2025 = { # IPHC TSD-001, 007, 029 and SA-01 Table 1
      cell(subset(i, measure == "relative_abundance_index" & region == "2A" & year == 2025),
        1.34, "fish per skate")
      cell(subset(i, measure == "landings_biomass" & region == "2A" & year == 2025), 372, "t")
      cell(subset(o, measure == "SSB" & scenario == "AAF short" & year == 2026), 105324, "t")
      cell(subset(o, measure == "SSB" & scenario == "Ensemble median" & year == 2026), 166, "million lb")
    },
    stop("No report checks for ", id)
  )
}

# Native US reports. Check a terminal catch in each data file. Compare
# population numbers separately from fleet catch numbers in the same table.
runs <- list(
  noaa_black_rockfish_oregon_2023 = list("datafile.dat", 2022, "Trawl_wdis"),
  noaa_west_coast_yelloweye_2025 = list("yelloweye_data.ss", 2024, "1_CA_TWL"),
  noaa_canary_rockfish_2023 = list("data.ss", 2022, "1_CA_TWL"),
  noaa_pacific_coast_dover_sole_2021 = list("2021_dover.dat", 2020, "CA"),
  noaa_chilipepper_2025 = list("Chili_2025.dat", 2024, "NoCA_HKL")
)
check_native <- function(id, i, o, folder) {
  run <- runs[[id]]
  year_end <- run[[2]]
  first_fleet <- run[[3]]
  report <- list.files(folder, "^Report[.]sso$", recursive = TRUE, full.names = TRUE)
  stopifnot(length(report) == 1L)
  data <- readLines(file.path(dirname(report), run[[1]]), warn = FALSE)
  raw <- grep(paste0("^\\s*", year_end, "\\s+1\\s+1\\s"), data, value = TRUE)[1]
  observed <- scan(text = raw, quiet = TRUE, comment.char = "#")
  chili <- id == "noaa_chilipepper_2025"
  cell(subset(i, year == year_end & type == "catch" & fleet == first_fleet &
    measure %in% c("catch_biomass", "landings_biomass", "total_biomass")),
    observed[4], if (chili) "metric tons" else "metric tonnes")

  lines <- trimws(readLines(report, warn = FALSE))
  section <- function(label) {
    first <- which(startsWith(lines, paste0(label, " report:")))
    stopifnot(length(first) == 1L)
    last <- min(which(seq_along(lines) > first & lines == ""))
    lines[(first + 1):(last - 1)]
  }
  beginning <- paste0(" ", year_end, " 1 ", year_end, " B TIME ")
  n <- read.table(text = grep(beginning, section("NUMBERS_AT_AGE"), value = TRUE))
  f <- read.table(text = grep(paste0(" ", year_end, " 1 TIME "), section("F_AT_AGE"), value = TRUE))
  m <- section("Natural_Mortality")
  dover <- id == "noaa_pacific_coast_dover_sole_2021"
  # Dover repeats one fixed schedule for each sex across report periods.
  m <- if (dover) {
    unique(read.table(text = grep("^1 [12] 1 1 ", m, value = TRUE)))
  } else read.table(text = grep(beginning, m, value = TRUE))
  by_age <- function(z, expected, unit_name) {
    stopifnot(nrow(z) == length(expected), all(z$unit == unit_name),
      all(sort(z$age) == seq_along(expected) - 1), all(z$value == expected[z$age + 1]))
  }
  stopifnot(nrow(n) == 2L, nrow(m) == 2L)
  for (row in 1:2) {
    if (id == "noaa_west_coast_yelloweye_2025") {
      z <- subset(o, region == c("California", "Oregon/Washington")[row] & sex == "combined")
    } else {
      z <- subset(o, sex == c("female", "male")[row])
    }
    by_age(subset(z, year == year_end & measure == "numbers_at_age" & is.na(fleet)),
      as.numeric(n[row, -(1:12)]), "thousand fish")
    rate <- if (chili) "yr-1" else "per year"
    by_age(subset(z, measure == "natural_mortality_at_age" &
      (if (dover) is.na(year) else year == year_end)),
      as.numeric(m[row, -seq_len(if (dover) 4 else 12)]), rate)
    # The first yelloweye fleet belongs to California only.
    if (n$V1[row] == 1) {
      values <- f[f$V2 == 1 & f$V3 == n$V3[row], -(1:7)]
      by_age(subset(z, year == year_end & measure == "fishing_mortality_at_age" &
        fleet == first_fleet), as.numeric(values), rate)
    }
  }
}

assessments <- tables$read("assessments", ids, "assessment_id")
for (id in ids) {
  i <- inputs[inputs$assessment_id == id, , drop = FALSE]
  o <- outputs[outputs$assessment_id == id, , drop = FALSE]
  if (id %in% names(runs)) {
    stock <- assessments$stock_id[assessments$assessment_id == id]
    check_native(id, i, o, file.path("source_cache", stock, id))
  } else check_report(id, i, o)
}
source("data-raw/tests/test_audit_ss_settings.R", local = TRUE)
cat("Additional Stock Synthesis source checks passed.\n")

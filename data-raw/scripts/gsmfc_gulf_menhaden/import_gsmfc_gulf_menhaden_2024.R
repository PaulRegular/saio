# From the repository root, run without arguments to verify the cached source
# and prepare records. Use --write once, after the candidate has been registered.
stock_id <- "gsmfc_gulf_menhaden"
assessment_id <- "gsmfc_gulf_menhaden_2024"
candidate_id <- "GSMFC:MENATGM"
manifest <- read.csv(file.path("data-raw/provenance", assessment_id, "sources.csv"))
read_report <- function(file) {
  i <- match(file, manifest$file)
  path <- file.path("source_cache", manifest$cache_folder[i], file)
  bytes <- readBin(path, "raw", n = file.size(path))
  stopifnot(length(bytes) == manifest$bytes[i],
            digest::digest(bytes, algo = "sha256", serialize = FALSE) == tolower(manifest$sha256[i]))
  suppressMessages(pdftools::pdf_text(bytes))
}
update <- read_report("SEDAR97.pdf")
benchmark <- read_report("SEDAR63.pdf")
stopifnot(grepl("GSMFC Number 328", update[1]), grepl("SEDAR 63", benchmark[1]))

# Read numeric rows without normalizing reported rounding or filling blank cells.
lines <- function(pages) trimws(unlist(strsplit(pages, "\n", fixed = TRUE)))
numbers <- function(x) scan(text = gsub(",", "", x, fixed = TRUE), quiet = TRUE)
table_rows <- function(pages, n, years) {
  annual <- grep("^(19|20)[0-9]{2} +", lines(update[pages]), value = TRUE)
  rows <- lapply(annual, numbers)
  stopifnot(all(lengths(rows) == n))
  result <- do.call(rbind, rows)
  stopifnot(all(result[, 1] == years), nrow(result) == length(years))
  result
}
fixed <- function(page, label) {
  x <- lines(benchmark[page])
  i <- grep(label, x, fixed = TRUE)
  stopifnot(length(i) == 1L)
  numbers(x[i + 1L])
}
years <- 1977:2023
ages <- 0:4
life <- grep("^[0-4][+]? +[01]\\.", lines(update[28]), value = TRUE)
life <- do.call(rbind, lapply(sub("4+", "4", life, fixed = TRUE), numbers))
stopifnot(all(life[, 1] == ages), ncol(life) == 5L,
  all(life[, 2] == fixed(325, "maturity-at-age for females")),
  all(life[, 3] == fixed(326, "age-dependent natural mortality")),
  all(life[, 4] == fixed(326, "time-invariant fecundity")),
  all(life[, 5] == fixed(326, "at age at spawning")))
fish_weight <- fixed(326, "at age at start of fishing year")
female <- fixed(325, "Proportion female by age")
landing_rows <- grep("^(19|20)[0-9]{2} +", lines(update[29]), value = TRUE)
landings <- matrix(numbers(paste(landing_rows, collapse = " ")), ncol = 2L, byrow = TRUE)
landings <- landings[order(landings[, 1]), ]
surveys <- grep("^(19|20)[0-9]{2} +", lines(update[30]), value = TRUE)
gill <- do.call(rbind, lapply(surveys, function(x) numbers(x)[1:3]))
seine <- do.call(rbind, lapply(surveys[lengths(lapply(surveys, numbers)) == 5L],
                               function(x) numbers(x)[c(1, 4, 5)]))
midpoints <- numbers(grep("^85 +95 +105", lines(update[31]), value = TRUE))
lengths_la <- table_rows(31, 16, 1996:2023)
age_comp <- table_rows(32:33, 6, years)
N <- table_rows(34:35, 6, years)
biomass <- table_rows(36:37, 5, years)
status <- table_rows(38:39, 5, years)
F_age <- table_rows(40:41, 6, years)
stopifnot(identical(as.integer(landings[, 1]), years),
          identical(as.integer(gill[, 1]), 1988:2023),
          identical(as.integer(seine[, 1]), 1996:2023),
          identical(midpoints, seq(85, 225, 10)),
          all(abs(rowSums(age_comp[, -1]) - 1) <= 0.00201),
          all(abs(rowSums(lengths_la[, -1]) - 1) <= 0.075),
          all(status[, 2] == F_age[, 4]))

stocks <- data.frame(
  stock_id, charbonneau_id = "", authority = "GSMFC",
  authority_stock_id = "Gulf of Mexico menhaden",
  scientific_name = "Brevoortia patronus", common_name = "Gulf menhaden",
  area = "Gulf of Mexico coastwide, Florida to Texas", region = "Gulf of Mexico",
  ocean = "Northwest Atlantic",
  notes = "One Gulf States Marine Fisheries Commission stock. NOAA Beaufort Laboratory provided BAM. Distinct from Atlantic menhaden (Brevoortia tyrannus).")
assessments <- data.frame(
  assessment_id, stock_id, assessment_year = 2024L,
  terminal_year = 2023L, estimate_terminal_year = 2023L, assessment_type = "update",
  model_family = "Beaufort Assessment Model (BAM)", model_version = "GDAR 04 / SEDAR 97 base run, AD Model Builder",
  is_current = TRUE, is_applied = TRUE, framework_year = 2018L,
  assessment_url = manifest$url[match("SEDAR97.pdf", manifest$file)],
  framework_url = manifest$url[match("SEDAR63.pdf", manifest$file)],
  data_url = "", model_url = "", repository_url = "",
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = paste("GSMFC 328, October 2024. Tables 1-10 and fixed benchmark settings.",
                "Spawning output is egg production. No 2024 projections or alternative runs.",
                "Composition sample sizes, the full working files and annual intervals were not recovered.",
                "See data-raw/source_reviews/gsmfc_gulf_menhaden.md."))

# Annual observations retain their source scales and sampling populations.
combined <- "Combined landings"
reduction <- "Commercial reduction"
adult <- "Louisiana gillnet"
juvenile <- "Louisiana, Alabama and Mississippi seine"
input <- function(type, measure, basis, value, unit, reference, notes,
                  year = NA_integer_, age = NA_integer_, fleet = "", survey = "",
                  sex = "", time = NA_real_, id = "", bin = NA_real_,
                  source = "official_table") {
  data.frame(assessment_id, type, measure, basis, fleet, survey, sex,
    region = "", season = "", year,
    year_basis = ifelse(is.na(year), "", "calendar_year"), age, value, unit,
    sampling_time = time, source_type = source, source_reference = reference,
    transformation = "none", notes, observation_id = id, length_bin = bin,
    length_bin_lower = NA_real_, length_bin_upper = NA_real_, sample_size = NA_real_,
    age_error = NA_integer_, partition = NA_integer_, weight_bin = NA_real_)
}
life_ref <- "SEDAR 97 Table 1"
bio_ref <- "SEDAR 97 section 3 and SEDAR 63 Appendix A2 pp. 300-301"
index_ref <- "SEDAR 97 Table 3 and SEDAR 63 Appendix A1 pp. 274-276"
age_year <- rep(years, each = 5)
length_year <- rep(lengths_la[, 1], each = length(midpoints))
values <- function(table) as.vector(t(table[, -1]))
inputs <- rbind(
  input("maturity", "maturity_at_age", "proportion", life[, 2], "proportion",
        life_ref, "Female maturity at spawning.", age = ages, sex = "female"),
  input("M", "natural_mortality_at_age", "per_year", life[, 3], "yr-1",
        life_ref, "Fixed across years. Age 4 is the plus group.", age = ages),
  input("biology", "fecundity_at_age", "egg_count", life[, 4], "eggs per mature female",
        life_ref, "Maturing ova, before multiplying by maturity and female abundance.",
        age = ages, sex = "female"),
  input("weight", "spawning_weight_at_age", "g_per_fish", life[, 5], "g per fish",
        life_ref, "January 1, including the stated zero at age 0.", age = ages, time = 0),
  input("biology", "proportion_female_at_age", "proportion", female, "proportion",
        bio_ref, "Fixed benchmark sex ratio.", age = ages, source = "native_model"),
  input("catch_weight", "catch_weight_at_age", "g_per_fish", fish_weight, "g per fish",
        bio_ref, "Fixed fishing-year weights. BAM reads wgt_middle for wholewgt_cR_mt.",
        age = ages, fleet = combined, source = "native_model"),
  input("catch", "landings_biomass", "biomass", landings[, 2], "1000 metric tons",
        "SEDAR 97 Table 2", "Commercial reduction, commercial bait and recreational landings combined.",
        year = years, fleet = combined),
  input("catch", "catch_cv", "relative_scale", 0.04, "ratio",
        "SEDAR 97 section 4.1.3 and SEDAR 63 section 6.2.1.4",
        "Constant assumed landings CV in the unchanged benchmark likelihood.",
        year = years, fleet = combined),
  input("index", "relative_abundance_index", "index_scale", gill[, 2], "relative index",
        index_ref, "Adult abundance, April-September. Midyear in BAM.",
        year = gill[, 1], survey = adult, time = 0.5),
  input("index", "abundance_index_cv", "relative_scale", gill[, 3], "ratio",
        index_ref, "Reported annual CV before any likelihood weighting.",
        year = gill[, 1], survey = adult, time = 0.5),
  input("index", "recruitment_index", "index_scale", seine[, 2], "relative index",
        index_ref, "Juvenile abundance, January-June. BAM selects age 0 only on April 1.",
        year = seine[, 1], survey = juvenile, time = 0.25),
  input("index", "recruitment_index_cv", "relative_scale", seine[, 3], "ratio",
        index_ref, "Reported annual CV for the juvenile index.",
        year = seine[, 1], survey = juvenile, time = 0.25),
  input("index", "proportion_at_length", "proportion_numbers", values(lengths_la), "proportion",
        "SEDAR 97 Table 4 and SEDAR 63 Appendices A1-A2",
        paste("Fork length bin midpoints in mm as printed. Only 85-225 mm published.",
              "Annual set counts unavailable, so sample_size is left blank."),
        year = length_year, survey = adult, time = 0.5,
        id = paste0("gillnet_length_", length_year), bin = midpoints),
  input("catch", "proportion_at_age", "proportion_numbers", values(age_comp), "proportion",
        "SEDAR 97 Table 5 and SEDAR 63 Appendix A1 get_age_comps",
        paste("Reduction only, ages 0-4+. Annual trip counts unavailable, so sample_size is left blank.",
              "Printed rounding retained."),
        year = age_year, age = ages, fleet = reduction, id = paste0("reduction_age_", age_year))
)

# Preserve annual BAM estimates and keep Table 10 period summaries separate.
output <- function(type, measure, value, unit, reference, notes, year = years,
                   age = NA_integer_, group = "", fleet = "",
                   scenario = "", source = "official_table") {
  data.frame(assessment_id, type, measure, fleet, survey = "", sex = "",
    region = "", season = "", year, age, age_group = group, value,
    se = NA_real_, lwr = NA_real_, upr = NA_real_, unit,
    source_type = source, source_reference = reference, notes, scenario)
}
# The first unit in Table 10 wraps onto another line. Read only numeric line ends.
benchmark_rows <- grep("^(1[.]32$|(F|SSB).* +[0-9,.]+$)", lines(update[42]), value = TRUE)
est <- as.numeric(gsub(",", "", sub(".* +", "", benchmark_rows), fixed = TRUE))
stopifnot(identical(est, c(1.32, 0.99, 1315586, 2631172, 0.47, 4525923, 0.35, 0.47, 3.44, 1.72)))
ref <- c("threshold_fishing_mortality", "target_fishing_mortality",
         "threshold_egg_production", "target_egg_production")
ratio <- c("F_ratio_to_threshold", "F_ratio_to_target",
           "egg_production_ratio_to_threshold", "egg_production_ratio_to_target")
outputs <- rbind(
  output("population", "numbers_at_age", values(N), "billion fish", "SEDAR 97 Table 6",
         "January 1. Age 4 is the plus group.", age_year, ages),
  output("recruitment", "recruitment", N[, 2], "billion fish", "SEDAR 97 Table 6, section 4.2.1",
         "Age-0 abundance at the start of the year.", age = 0L),
  output("biomass", "biomass_at_age", values(biomass), "1000 metric tons",
         "SEDAR 97 Table 7", "January 1. Only ages 1-4+ reported.",
         rep(years, each = 4), 1:4),
  output("mortality", "fishing_mortality_summary", status[, 2], "yr-1",
         "SEDAR 97 Table 8", "Full F. Age 2 has selectivity one.", fleet = combined),
  output("population", "total_egg_production", status[, 4], "billion eggs",
         "SEDAR 97 Tables 8 and 10", "January 1 fecundity. The report calls this SSB."),
  output("management", ratio[1], status[, 3], "ratio",
         "SEDAR 97 Table 8", "Annual full F divided by the F = M threshold."),
  output("management", ratio[3], status[, 5], "ratio",
         "SEDAR 97 Table 8", "Annual egg production relative to 25% of unfished equilibrium."),
  output("mortality", "fishing_mortality_at_age", values(F_age), "yr-1",
         "SEDAR 97 Table 9", "Instantaneous fishing mortality. Age 4 is the plus group.",
         age_year, ages, fleet = combined),
  output("management", ref, est[1:4], rep(c("yr-1", "billion eggs"), each = 2),
         "SEDAR 97 Table 10", c("F = geometric mean M for ages 0-2.", "F = 0.75 M.",
            "25% of unfished equilibrium.", "50% of unfished equilibrium."),
         year = NA_integer_, scenario = "Base run, current selectivity"),
  output("management", c("mean_fishing_mortality", "mean_egg_production", ratio),
         est[5:10], c("yr-1", "billion eggs", rep("ratio", 4)), "SEDAR 97 Table 10",
         "Terminal three-year geometric mean or its ratio to a reference point.",
         year = NA_integer_, scenario = "Base run, 2021-2023 geometric mean"),
  output("management", "equilibrium_landings", c(763458, 662989), "metric tons",
         "SEDAR 97 section 4.2.2", "Equilibrium landings at recent selectivity.",
         year = NA_integer_, scenario = c("F = M", "F = 0.75 M"), source = "official_document")
)

# Model assumptions follow the update and its explicitly retained benchmark.
assumption <- function(component, setting, value, reference = "SEDAR 97 section 4.1.3",
                       fleet = "", survey = "", notes = "") {
  data.frame(assessment_id, component, fleet, survey, sex = "", region = "",
             season = "", setting, value, source_reference = reference, notes)
}
framework <- "SEDAR 97 section 4.1.3 and SEDAR 63 sections 6.2.1.3-4, Appendices A1-A2"
assumptions <- rbind(
  assumption("population", "structure", "One closed coastwide stock, annual steps from 1977 to 2023, ages 0-4+.", framework),
  assumption("population", "plus_group", "4"),
  assumption("N", "initialization", "Equilibrium at estimated initial F with estimated log deviations for ages 1-4+.", framework),
  assumption("N", "cohort_transition", "Exponential survival with Z = F + M. Age 4 accumulates survivors."),
  assumption("recruitment", "model", "Age 0, Beverton-Holt, estimated log R0 and annual log deviations. Steepness fixed at 0.99.", framework),
  assumption("recruitment", "variation", "Independent yearly log deviations. Benchmark fixed log SD 0.6 and autocorrelation zero.", framework),
  assumption("M", "model", "Fixed age vector, constant over years. Lorenzen curve scaled to M = 1.10 at age 2.", "SEDAR 97 sections 3.1 and 4.1.3, Table 1"),
  assumption("biology", "spawning", "January 1 egg production sums N times female fraction, female maturity and fecundity at age.", framework),
  assumption("biology", "growth", "Fixed von Bertalanffy parameters Linf 236.2 mm FL, K 0.331, t0 -1.744. Normal length at age with estimated CV.", framework),
  assumption("biology", "weight", "Separate time-invariant spawning and fishery weights at age.", bio_ref),
  assumption("F", "model", "Annual estimated full F multiplied by selectivity at age.", fleet = combined),
  assumption("F", "selectivity", "Dome-shaped. Ages 0, 2, 3 and 4+ reported as 0, 1, 0.87 and 0.87. Age 1 estimated in two blocks.",
             "SEDAR 97 section 4.1.3, Figure 14 and Table 9. SEDAR 63 Appendices A1-A2", fleet = combined,
             notes = "Section 4.1.3 starts block two in 1997. Figure 14, Table 9 F ratios and benchmark code support 1996. Age-0 benchmark logit -9 rounds to zero."),
  assumption("catch", "model", "One Baranov fleet includes reduction, bait and recreational landings. Discards ignored.", framework, fleet = combined),
  assumption("catch", "likelihood", "Lognormal landings in thousand metric tons. CV 0.04 and weight 1 in the benchmark.", framework, fleet = combined),
  assumption("catch", "age_composition", "Dirichlet multinomial on reduction age proportions with estimated dispersion. Annual trips sampled, weight 1. No ageing error correction in the base run.", framework, fleet = reduction),
  assumption("index", "timing", "0.25", index_ref, survey = juvenile, notes = "January-June. April 1 in BAM."),
  assumption("index", "timing", "0.5", index_ref, survey = adult, notes = "April-September. Midyear in BAM."),
  assumption("index", "selectivity", "Age 0 only, fixed.", survey = juvenile),
  assumption("index", "selectivity", "Estimated two-parameter logistic.", survey = adult),
  assumption("q", "model", "Estimated time-invariant q.", survey = c(adult, juvenile)),
  assumption("index", "likelihood", "Lognormal, annual CV. Weight 1.", framework, survey = juvenile),
  assumption("index", "likelihood", "Lognormal, annual CV. Weight 4.", "SEDAR 97 Table 3 and section 4.2.1, SEDAR 63 Appendix A1 lk_lognormal",
             survey = adult, notes = "BAM divides CV by weight before computing log variance. Table 3 CVs are unmodified. The 2018 data file instead used a constant 0.25."),
  assumption("index", "length_composition", "Dirichlet multinomial with estimated dispersion and annual sets sampled. Benchmark weight 1.", framework, survey = adult),
  assumption("uncertainty", "method", "Mixed Monte Carlo and bootstrap ensemble, 5000 trials before trimming. Annual numerical intervals unavailable.", "SEDAR 97 sections 4.1.6 and 4.2.4")
)

candidate_path <- "database/candidates.csv"
register <- read.csv(candidate_path, colClasses = "character", na.strings = "", fileEncoding = "UTF-8")
row <- which(register$candidate_id == candidate_id)
stopifnot(length(row) == 1L, register$scientific_name[row] == stocks$scientific_name)
candidates <- register[row, ]
candidates$matched_stock_id <- stock_id
candidates$match_status <- "matched"
candidates$import_status <- "partial"
candidates$decision_reason <- paste("Partial 2024 import from SEDAR 97 with retained fixed settings from SEDAR 63.",
  "Age-0 seine data are usable. The reduction age sample has narrower coverage than the combined landings,",
  "and the adult index has lengths but no age composition.")
records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                inputs = inputs, outputs = outputs)
for (name in names(records)) {
  header <- names(read.csv(text = readLines(file.path("database", paste0(name, ".csv")), n = 1L)))
  stopifnot(identical(names(records[[name]]), header))
}
if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
  source("data-raw/scripts/shared/candidate_register_io.R")
  stopifnot(register$match_status[row] == "new", register$import_status[row] == "not_started",
            !stock_id %in% read.csv("database/stocks.csv")$stock_id,
            !assessment_id %in% read.csv("database/assessments.csv")$assessment_id)
  for (name in names(records)) {
    write.table(records[[name]], file.path("database", paste0(name, ".csv")),
                sep = ",", append = TRUE, row.names = FALSE, col.names = FALSE,
                qmethod = "double", na = "", eol = "\n")
  }
  replace_candidate_register_row(candidate_path, row, candidates, candidate_id)
}
message(assessment_id, " prepared ", nrow(inputs), " inputs, ", nrow(outputs),
        " outputs and ", nrow(assumptions), " assumptions.")

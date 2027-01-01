# Shared by the two biological stocks in SARDI Research Report 1155.
# Run a stock's import script from the repository root. Append only with --write.
import_snapper <- function(stock_id) {
  stopifnot(stock_id %in% c("sardi_snapper_sgwc", "sardi_snapper_gsv"))
  sg <- stock_id == "sardi_snapper_sgwc"
  code <- if (sg) "SG/WCS" else "GSVS"
  name <- if (sg) "Spencer Gulf / West Coast" else "Gulf St Vincent"
  area <- if (sg) "1-33" else "34-36, 40-43, 44A, 44B"
  first <- if (sg) 2013L else 2014L
  assessment_id <- paste0(stock_id, "_2022")
  candidate_id <- if (sg) "SARDI:SNAPPER-SGWC" else "SARDI:SNAPPER-GSV"
  dir <- "data-raw/provenance/shared/sardi_snapper_2022"
  manifest <- read.csv(file.path(dir, "sources.csv"))
  read_rows <- function(file) {
    file <- paste0("transcriptions/", file)
    path <- file.path(dir, file)
    # Normalize Git line endings for the tracked transcriptions.
    raw <- charToRaw(paste0(paste(readLines(path), collapse = "\n"), "\n"))
    spec <- manifest[manifest$file == file, ]
    stopifnot(nrow(spec) == 1L, length(raw) == spec$bytes,
              digest::digest(raw, serialize = FALSE, algo = "sha256") == tolower(spec$sha256))
    full <- read.csv(path)
    full[full$stock == code, ]
  }
  depm <- read_rows("depm.csv")
  perf <- read_rows("performance.csv")
  stopifnot(identical(depm$year, c(first, 2018L, 2019L, 2021L)),
            max(abs(depm$survey_kg / depm$total_kg - depm$Prop_DEPM)) < 0.001,
            sum(!is.na(perf$fishable_t)) == 3L, nrow(perf) == 5L)

  stocks <- data.frame(
    stock_id, charbonneau_id = "", authority = "SARDI", authority_stock_id = code,
    scientific_name = "Chrysophrys auratus", common_name = "Snapper",
    area = paste0(name, ", South Australia (MFAs ", area, ")"),
    region = "South Australia", ocean = "Southern Ocean",
    notes = paste("Drew et al. (2022), Table 2-1. Biological stock.",
      if (sg) "Separate from Gulf St Vincent." else "MFA 44B also appears in the South-East management zone."))
  assessments <- data.frame(
    assessment_id, stock_id, assessment_year = 2022L, terminal_year = 2022L,
    estimate_terminal_year = 2022L, assessment_type = "stock assessment",
    model_family = "SnapEst", model_version = "2022 catch-conditioned base run",
    is_current = TRUE, is_applied = TRUE, framework_year = NA_integer_,
    assessment_url = unique(manifest$url), framework_url = "", data_url = "",
    model_url = "", repository_url = "", assumptions_status = "partial",
    inputs_status = "partial", outputs_status = "partial",
    notes = paste0("SARDI 1155, final summer October 2021 to March 2022. ",
      "Same-unit fallback. PIRSA lists a newer 2025 assessment, but its report could not be verified here. ",
      "No later values included. See data-raw/source_reviews/", stock_id, ".md."))

  # Preserve survey years and published spatial factors. Do not expand survey biomass.
  survey <- "Daily egg production method (DEPM)"
  timing <- paste0("Sampled ", depm$dates, ". Mid-summer model comparison at 0.25 of the October year.")
  input <- function(type, measure, basis, value, unit, ref, notes, time = 0.25) {
    data.frame(assessment_id, type, measure, basis, fleet = "", survey, sex = "",
      region = code, season = "October-March", year = depm$year, year_basis = "model_year",
      age = NA_integer_, value, unit, sampling_time = time, source_type = "official_table",
      source_reference = paste("Drew et al. (2022)", ref), transformation = "none",
      notes, observation_id = paste0("DEPM_", depm$year), length_bin = NA_real_,
      length_bin_lower = NA_real_, length_bin_upper = NA_real_, sample_size = NA_real_,
      age_error = NA_integer_, partition = NA_integer_, weight_bin = NA_real_)
  }
  inputs <- rbind(
    input("index", "total_biomass", "biomass", depm$SB_t, "t",
      "Tables 4-1 and 4-7, equation 9.4.11",
      paste("Survey-area spawning biomass compared with scaled legal-size biomass.", timing)),
    input("index", "index_sd", "index_scale", depm$SE_t, "t", "Table 4-7",
      "Reported SE of DEPM biomass on the original scale. The fitted likelihood uses fixed SDs whose exact values were not independently verified."),
    input("covariate", "regional_scaling_value", "native_covariate", depm$Prop_DEPM,
      "proportion", "Table 5-1, equation 9.4.11",
      sprintf("Prop_DEPM multiplies predicted biomass. Commercial catch for %s, %d kg inside survey out of %d kg. Keep printed multiplier.",
              depm$catch_period, depm$survey_kg, depm$total_kg), NA_real_)
  )

  biomass <- perf[!is.na(perf$fishable_t), ]
  harvest <- perf[!is.na(perf$harvest_fraction), ]
  section <- if (sg) "7.2.1" else "7.2.2"
  output <- function(type, measure, year, value, unit, ref, notes,
                     se = NA_real_, source = "official_document") {
    data.frame(assessment_id, type, measure, fleet = "", survey = "", sex = "",
      region = code, season = "", year, age = NA_integer_, age_group = "", value,
      se, lwr = NA_real_, upr = NA_real_, unit, source_type = source,
      source_reference = paste("Drew et al. (2022)", ref), notes, scenario = "")
  }
  conflict <- !is.na(biomass$SE_section7_t) & biomass$SE_section7_t != biomass$SE_summary_t
  outputs <- rbind(
    output("biomass", "fishable_biomass", biomass$year, biomass$fishable_t, "t",
      ifelse(biomass$year == 2022L, "Table E-1", paste("executive summary and section", section)),
      paste("Annual fishable biomass at legal size (380 mm), not spawning biomass.",
            ifelse(conflict, "SE omitted. Executive summary gives 103 t and section 7.2.1 gives 104 t.",
                   "SE in tonnes.")),
      ifelse(conflict, NA_real_, biomass$SE_summary_t),
      ifelse(biomass$year == 2022L, "official_table", "official_document")),
    output("mortality", "harvest_rate", harvest$year, harvest$harvest_fraction, "proportion",
      c(if (sg) "section 5.3.1" else "section 5.3.2", "Table E-1 (2021 column)"),
      "Annual catch weight divided by mean annual fishable biomass. The table reports 2021 as 0%.",
      source = c("official_document", "official_table")),
    output("biology", "egg_production_percent_pristine", 2022L,
      perf$egg_percent_pristine[perf$year == 2022L], "percent",
      paste("section", section, "and Appendix 9.4.6"),
      "Total egg production as a percentage of the unfished projection using 1982-2009 mean recruitment.")
  )

  assumption <- function(component, setting, value, ref = "section 5.2", fleet = "", index = "", notes = "") {
    data.frame(assessment_id, component, fleet, survey = index, sex = "", region = code,
               season = "", setting, value, source_reference = paste("Drew et al. (2022)", ref), notes)
  }
  fleets <- c("Handline", "Longline", "Hauling net and minor gears", "Other commercial", "Charter", "Recreational")
  assumptions <- rbind(
    assumption("population", "structure", "77 half-years from October 1983 to March 2022. Summer October-March, winter April-September. Region, cohort and length slices within age.",
               "section 5.2 and Appendix 9.4.3"),
    assumption("population", "age_range", "Half-year age codes 5 to 48+. Age code 5 starts at two years.", "Appendices 9.4.2-3"),
    assumption("N", "cohort_transition", "Pope approximation. Growth into legal size, half M, mid-step removals, remaining half M.", "equation 9.4.7"),
    assumption("N", "initialization", "unknown", "Appendix 9.4.3"),
    assumption("R", "model", "Free age-2 recruits each October, labelled by spawning year. 2019 and 2020 set to a minimum of 1000 fish.",
               "section 5.2 and Appendix 9.4.6"),
    assumption("M", "model", "Fixed instantaneous M = 0.05 in the half-year transition.", "section 5.2 and equation 9.4.7"),
    assumption("F", "selectivity", c("Decreasing logistic in half-year age.", "Increasing logistic in length."),
               "Appendix 9.4.4", fleet = fleets[1:2], notes = "Legal size threshold 380 mm."),
    assumption("catch", "conditioning", c(rep("Commercial weight in kg.", 4), "Charter numbers.", "Recreational numbers."),
               "section 5.2 and Appendix 9.4.4", fleet = fleets,
               notes = c(rep("Includes adult sampling removals from January 2020 to January 2022.", 2),
                         "Hauling nets to 1993.", "Other commercial gears grouped.",
                         "Logbooks from September 2005.", "Surveys 2000/01, 2007/08, 2013/14. Interpolation based on 2007/08.")),
    assumption("catch", "age_composition", "Multinomial on length-adjusted counts rescaled to observed sample size by region, half-year and gear.",
               "section 5.2 and equation 9.4.12", fleet = fleets[1:2],
               notes = if (sg) "1999-2011 and 2013-2021." else "1999-2003, 2005-2011 and 2013-2021."),
    assumption("catch", "length_data", "Length moments by age also fitted.", "Appendix 9.4.5", fleet = fleets[1:2]),
    assumption("index", "likelihood", paste("Lognormal kg/fisher-day through summer starting", first),
               "Appendix 9.4.5", index = "Handline CPUE"),
    assumption("q", "model", "Estimated by region, season and gear against vulnerable mid-step biomass.",
               "equation 9.4.8", index = "Handline CPUE"),
    assumption("index", "likelihood", "Normal with fixed survey-specific SD. Multiply model mid-step fishable biomass by survey coverage fraction.",
               "equation 9.4.11", index = survey),
    assumption("index", "sampling_time", "0.25", "section 5.2 and equation 9.4.11", index = survey,
               notes = "Model position halfway through October-March. Table 4-1 dates can fall in January of the following calendar year."),
    assumption("biology", "growth", "Generalized von Bertalanffy growth. SnapEst re-estimates K and the scale of length variation.", "Appendices 9.1 and 9.4.1"),
    assumption("biology", "weight_at_length", "Mean weight = 4.00e-8 * total length^2.8, shared across regions.", "Appendix 9.1 p. 120"),
    assumption("biology", "maturity_at_age", "All ages from 2 mature for egg production. Both sublegal and legal females included.", "section 5.2 and Appendix 9.4.6"),
    assumption("biology", "egg_production", "Equal sexes. Batch fecundity = 61398 * weight^0.9942. Pristine reference uses near-zero catches and 1982-2009 mean recruitment.", "Appendix 9.4.6"),
    assumption("uncertainty", "method", "Maximum likelihood point estimates. SEs for selected fishable biomass estimates.", "section 5.2 and Table E-1")
  )

  path <- "database/candidates.csv"
  register <- read.csv(path, colClasses = "character", na.strings = "", fileEncoding = "UTF-8")
  row <- which(register$candidate_id == candidate_id)
  stopifnot(length(row) == 1L, register$candidate_unit_id[row] == stock_id,
            register$official_stock_id[row] == code, register$scientific_name[row] == stocks$scientific_name)
  candidate <- register[row, ]
  candidate$matched_stock_id <- stock_id
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"
  candidate$decision_reason <- paste("Partial 2022 SnapEst import. Four DEPM estimates with SEs, spatial factors and selected performance indicators.",
                                     "No verified half-year catches, corrected age counts or handline series. Recheck the newer 2025 report.")
  records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions, inputs = inputs, outputs = outputs)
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
      write.table(records[[name]], file.path("database", paste0(name, ".csv")), sep = ",",
                  append = TRUE, row.names = FALSE, col.names = FALSE, qmethod = "double", na = "")
    }
    replace_candidate_register_row(path, row, candidate, candidate_id)
  }
  message(assessment_id, " prepared ", nrow(inputs), " inputs, ", nrow(outputs),
          " outputs and ", nrow(assumptions), " assumptions.")
}

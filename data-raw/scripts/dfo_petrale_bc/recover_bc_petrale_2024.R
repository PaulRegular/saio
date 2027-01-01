# Update the existing five-table subset for dfo_petrale_bc_2024.
# Run from the SAIO root. The original posterior and full-ensemble summaries
# are separate from these base-M model inputs and are left untouched.
recover_bc_petrale_2024 <- function(tables, supplement = file.path(
    "source_cache", "dfo_petrale_bc", "dfo_petrale_bc_2024", "Petrale_Supplement.docx")) {
  id <- "dfo_petrale_bc_2024"
  stopifnot(identical(as.character(tables$assessments$assessment_id), id),
    identical(as.character(tables$stocks$stock_id), "dfo_petrale_bc"),
    all(tables$inputs$assessment_id == id), all(tables$assumptions$assessment_id == id),
    all(tables$outputs$assessment_id == id))
  doi <- "https://doi.org/10.5281/zenodo.17236771"
  report <- "https://publications.gc.ca/collections/collection_2026/mpo-dfo/fs70-5/Fs70-5-2026-068-eng.pdf"
  native <- paste(doi, "Petrale_Supplement.docx E.2")
  control <- paste(doi, "Petrale_Supplement.docx E.1")

  # The pinned Word file has one line per paragraph and explicit tabs between
  # fields. Reading only paragraph text without tabs concatenates adjacent cells.
  stopifnot(unname(tools::md5sum(supplement)) == "f12fe1b0a95f4f8faa6923552cc4bb41")
  xml <- local({
    con <- unz(supplement, "word/document.xml", open = "rb")
    on.exit(close(con))
    rawToChar(readBin(con, "raw", n = 10000000L))
  })
  xml <- gsub("<w:tab */>", " ", xml)
  lines <- gsub("<[^>]*>", "", strsplit(xml, "</w:p>", fixed = TRUE)[[1]])
  block <- function(i) utils::read.table(text = lines[i], header = FALSE)
  catch <- block(244:329)
  index <- block(343:374)
  ages <- block(414:444)
  error <- as.numeric(block(403))
  control_par <- block(53:72)
  stopifnot(startsWith(lines[222], "E.2. Data File"),
    identical(catch$V1, 1938:2023), all(catch$V2 == 1 & catch$V3 == 1),
    round(mean(tail(catch$V4, 5))) == 630, all(catch$V4 > 0 & catch$V5 > 0),
    identical(as.integer(table(index$V3)), c(12L, 10L, 10L)),
    all(index$V2 == ifelse(index$V3 == 2, 7, 6)), all(index$V4 > 0 & index$V5 > 0),
    identical(as.integer(table(ages$V3)), c(7L, 8L, 8L, 8L)),
    identical(as.integer(block(397)), 1:22), ncol(ages) == 53L,
    all(ages$V2 == 6 & ages$V4 == 3 & ages$V5 == 0 & ages$V6 == 1),
    all(ages$V7 == -1 & ages$V8 == -1 & ages$V9 > 0),
    all(ages[10:53] >= 0), max(abs(rowSums(ages[10:53]) - 1)) < 2e-6,
    length(error) == 23L, all(error > 0), all(block(402) == -1),
    all(control_par$V7 < 0), all(control_par$V3[c(1, 13)] == 0.154286))

  fleets <- c("Fishery", "QCS_SYNOPTIC", "HS_SYNOPTIC", "WCVI_SYNOPTIC")
  old <- tables$inputs
  original <- old[old$measure %in% c("fixed_mortality_medium", "fixed_mortality_low",
                                     "fixed_mortality_high"), , drop = FALSE]
  stopifnot(nrow(original) == 3L)
  original$notes[original$measure == "fixed_mortality_medium"] <- paste(
    "Reported baseM scalar rounded to three decimals, with 50% ensemble weight.",
    "The base control fixes both sexes at 0.154286 per year.")
  input <- function(type, measure, basis, value, unit, section, ...) {
    rows <- old[rep(NA_integer_, length(value)), , drop = FALSE]
    rows$assessment_id <- id
    rows$type <- type
    rows$measure <- measure
    rows$basis <- basis
    rows$value <- value
    rows$unit <- unit
    rows$region <- "BC coast"
    rows$source_type <- "native_model"
    rows$source_reference <- paste(native, section)
    fields <- list(...)
    for (key in names(fields)) rows[[key]] <- fields[[key]]
    rows$year_basis[!is.na(rows$year)] <- "calendar_year"
    rows
  }
  # Fishery totals are annual. Fleet timing -1 denotes annual catch.
  catch_rows <- input("catch", "total_biomass", "biomass", catch$V4, "t", "Catch data",
    year = catch$V1, fleet = fleets[1], season = "1", sex = "combined")
  catch_se <- input("catch", "catch_se", "native_scale", catch$V5, "SS3 catch_se",
    "Catch data, catch_se", year = catch$V1, fleet = fleets[1], season = "1",
    sex = "combined", notes = "Supplied catch_se field for the hybrid F method.")
  survey_rows <- input("index", "total_biomass", "biomass", index$V4, "t", "CPUE data",
    year = index$V1, survey = fleets[index$V3], sex = "combined",
    sampling_time = (index$V2 - 1) / 12,
    transformation = "SS3 index month converted to (month - 1) / 12.")
  survey_sd <- input("index", "log_index_sd", "log_scale", index$V5, "log SD",
    "CPUE data, lognormal errors", year = index$V1, survey = fleets[index$V3],
    sex = "combined", sampling_time = (index$V2 - 1) / 12,
    transformation = "SS3 index month converted to (month - 1) / 12.",
    notes = "Supplied log SD before the additional survey-specific uncertainty.")
  k <- rep(seq_len(nrow(ages)), each = 44)
  fleet <- ages$V3[k]
  composition <- input(ifelse(fleet == 1, "catch", "index"), "proportion_at_age",
    "proportion_numbers", as.vector(t(as.matrix(ages[10:53]))), "proportion", "Age compositions",
    fleet = ifelse(fleet == 1, fleets[1], NA_character_),
    survey = ifelse(fleet == 1, NA_character_, fleets[fleet]),
    age = rep(1:22, length.out = length(k)), year = ages$V1[k],
    sex = rep(rep(c("female", "male"), each = 22), nrow(ages)),
    sample_size = ages$V9[k], age_error = ages$V6[k], partition = ages$V5[k],
    sampling_time = ifelse(fleet == 1, NA_real_, (ages$V2[k] - 1) / 12),
    observation_id = paste0("age:", k),
    notes = paste("Native month 6, age bins 1 through 22+, sex code 3.",
      "Female and male proportions sum jointly to one. Preserve the supplied sample size.",
      "Fishery timing is annual. For surveys month 6 corresponds to 5/12."))
  age_error <- input("biology", "ageing_error_sd", "age_error_sd", error, "years",
    "Ageing error definition 1", age = 0:22, age_error = 1,
    notes = "The SS3 mean-age row contains -1 flags. These are the supplied SDs.")
  tables$inputs <- rbind(original, catch_rows, catch_se, survey_rows, survey_sd, composition, age_error)
  rownames(tables$inputs) <- NULL

  a <- tables$assumptions
  update <- function(component, setting, value, reference = control, notes = NA_character_) {
    i <- which(a$component == component & a$setting == setting)
    stopifnot(length(i) > 0, length(value) %in% c(1L, length(i)))
    a$value[i] <<- value
    a$source_reference[i] <<- reference
    a$notes[i] <<- notes
  }
  update("assessment", "record_scope", paste("2024 advice ensemble and public SSB subsample.",
    "The archived SS3 inputs and control describe the base-M component."), paste(report, "Appendix E"))
  update("population", "age_range", "0-22", native, "Population ages. Observed ages use bins 1-22+.")
  update("population", "plus_group", "22", native)
  update("population", "initial_conditions", "Unfished in 1938. No initial F parameters.", paste(report, "section 2.3"))
  update("N", "process", "Annual survival under M and fishing mortality with recruitment deviations. One area and no movement.")
  update("recruitment", "recruitment_age", "0", control, "Settlement in month 1 at age 0. The first observed age bin is 1.")
  update("recruitment", "stock_recruit", paste("Beverton-Holt with estimated log R0 and steepness.",
    "Log recruitment SD fixed at 0.636 and autocorrelation fixed at zero.",
    "Early deviations start in 1938. Main deviations cover 1986-2019.",
    "Bias adjustment ramps up from 1984.7 to 1998.5 and down from 2015.9 to 2018.4, maximum 0.8113."))
  update("M", "parameter_activation", "The base-M control fixes M at 0.154286 per year for each sex, with a negative estimation phase.")
  update("F", "selectivity", paste("SS3 hybrid F, maximum 4, four tuning iterations.",
    "Age selectivity uses pattern 20 with an asymptotic shape and male offsets. No time-varying selectivity."))
  update("catch", "fleets", "One coastwide trawl fishery, fleet 1. Annual removals in tonnes including discards, 1938-2023.", native)
  update("catch", "age_compositions", paste("Seven unsorted fishery samples in 2004-2013.",
    "Joint female and male proportions in 22 age bins, multinomial likelihood with bootstrap sample sizes."),
    paste(native, "and", report, "section 2.1"))
  update("biology", "growth", paste("Fixed sex-specific von Bertalanffy growth. Age-1 length, asymptote (cm), K, young and old CVs,",
    "weight (kg) coefficient and exponent for length in cm. Females 16.4333, 55.1554, 0.163932, 0.186, 0.0758065, 4.95918e-6, 3.23635.",
    "Males 16.453, 43.4748, 0.233281, 0.136, 0.0533245, 6.94377e-6, 3.13357. CV varies with length."))
  update("biology", "maturity", "Fixed female age logistic, SS3 option 2. First mature age 1, midpoint 5.70414, slope parameter -0.769906. Fecundity proportional to weight.")
  update("biology", "spawning_time", "0", native, "Spawning occurs at the start of the year, SS3 month 1.")
  update("source", "missing_material", paste("Separate low- and high-M configurations, complete ensemble posterior draws,",
    "and annual N and F at age remain unresolved. Figures 43, 48, 50 and 51 supply approximate ensemble series."), paste(report, "Appendix E"))
  update("index", "observation_model", "Biomass in tonnes, lognormal errors with supplied log SD and separately estimated extra survey uncertainty.", paste(native, "and E.1"))
  update("index", "age_compositions", "Eight joint-sex multinomial age compositions, month 6. Sample sizes come from the native file.", native)
  surveys <- a$survey[a$component == "index" & a$setting == "sampling_time"]
  stopifnot(setequal(surveys, fleets[-1]))
  update("index", "sampling_time", ifelse(surveys == fleets[2], "0.5", as.character(5/12)),
    native, "Biomass index timing. QCS uses month 7, HS and WCVI use month 6. Composition month is separately recorded.")
  update("q", "selectivity", "Analytical survey catchability with separate time-invariant asymptotic age selectivity by survey, SS3 pattern 20 with male offsets.")
  source("data-raw/scripts/dfo_petrale_bc/bc_petrale_ensemble.R", local = TRUE)
  extra <- bc_petrale_research_outputs(file.path(dirname(supplement), "Fs70-5-2026-068-eng.pdf"))
  prior <- tables$outputs
  tables$outputs <- rbind(prior[!prior$scenario %in% unique(extra$scenario), , drop = FALSE], extra)
  tables$assumptions <- a
  tables$assessments$is_current <- TRUE
  tables$assessments$framework_url <- report
  tables$assessments$data_url <- doi
  tables$assessments$model_url <- doi
  tables$assessments$model_version <- "SS3 3.30 (baseM)"
  tables$assessments$notes <- paste("2024 coastwide assessment, SAR 2025/002 and Research Document 2026/068.",
    "The Zenodo deposit refers to 2025. Its base-M control and 1938-2023 data match the detailed assessment.",
    "The starter header identifies 3.30.18.00. Exact production executable and low/high-M controls unverified.",
    "Scenario ensemble identifies the published 1938-2023 SSB, recruitment and scalar F series. Recruitment scale from Figure 51. Separate component estimates and public SSB subset.")
  tables
}

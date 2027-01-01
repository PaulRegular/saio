# Run at the SAIO root. The PDF must match the source manifest.
stock <- "qld_yellowfin_bream_seq"
id <- "qld_yellowfin_bream_seq_2019"
manifest <- read.csv("data-raw/provenance/qld_yellowfin_bream_seq_2019/sources.csv")
report <- file.path("source_cache", "shared", "qld_south_east_2019", manifest$file)
bytes <- readBin(report, "raw", n = manifest$bytes)
stopifnot(file.size(report) == manifest$bytes,
          digest::digest(bytes, algo = "sha256", serialize = FALSE) == manifest$sha256)
pages <- pdftools::pdf_text(report)
lines <- function(page) strsplit(pages[page], "\n")[[1]]
ref <- function(location) paste("Queensland DAF South East Queensland yellowfin bream (2019)", location)
stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "Queensland DAF",
  authority_stock_id = "South East Queensland yellowfin bream", scientific_name = "Acanthopagrus australis",
  common_name = "South East Queensland yellowfin bream", area = "Moreton and Fraser regions, South East Queensland",
  region = "Eastern Australia", ocean = "Southwest Pacific",
  notes = "Assessment unit defined in the Queensland report.")
assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = 2019,
  terminal_year = 2017, estimate_terminal_year = 2017, assessment_type = "full_assessment",
  model_family = "SAIGE", model_version = NA, is_current = TRUE, is_applied = TRUE,
  framework_year = NA, assessment_url = manifest$url, framework_url = NA,
  data_url = manifest$url, model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = "Combined Moreton and Fraser assessment. Age-at-length arrays unresolved. Standardised commercial catch rates by region.")
render <- function(page, dpi = 100) {
  suppressMessages(pdftools::pdf_render_page(report, page, dpi = dpi, numeric = TRUE))
}
input <- function(type, measure, basis, value, unit, ref, year = NA, age = NA,
                  fleet = NA, survey = NA, sex = NA, note = NA, origin = "official_table",
                  change = NA, group = NA) {
  data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex,
             region = NA, season = NA, year,
             year_basis = ifelse(is.na(year), NA, "model_year"), age, value, unit,
             sampling_time = NA, source_type = origin, source_reference = ref,
             transformation = change, notes = note, observation_id = group, length_bin = NA,
             length_bin_lower = NA, length_bin_upper = NA, sample_size = NA,
             age_error = NA, partition = NA, weight_bin = NA)
}
out <- function(type, measure, value, unit, ref, year = NA, se = NA, lwr = NA, upr = NA,
                sex = NA, note = NA, origin = "official_table", scenario = "base") {
  data.frame(assessment_id = id, type, measure, fleet = NA, survey = NA, sex,
             region = NA, season = NA, year, age = NA, age_group = NA, value,
             se, lwr, upr, unit, source_type = origin, source_reference = ref,
             notes = note, scenario)
}
setting <- function(component, setting, value, ref, fleet = NA, survey = NA, note = NA) {
  data.frame(assessment_id = id, component, fleet, survey, sex = NA, region = NA,
             season = NA, setting, value, source_reference = ref, notes = note)
}

source("data-raw/scripts/shared/qld_south_east_2019.R")
harvest <- harvest_panel(33, 115:450, 460, 326/600, "Figure 2.1c")
fig <- render(42)
indices <- rbind(
  cpue_panel(fig, 135:370, 178, 679, 1988, 450, 279/40, "Moreton", "gillnet", "Figure 3.2a"),
  cpue_panel(fig, 619:807, 178, 679, 1997, 886, 280/150, "Moreton", "tunnel net", "Figure 3.2b"),
  cpue_panel(render(43), 140:310, 178, 679, 1988, 437, 337/30, "Fraser", "gillnet", "Figure 3.2c"))
fig <- render(71)
population <- rbind(
  population_panel(render(70), 256:537, 700, 602, 352/7000, "exploitable_biomass", "Figure 5.1a"),
  population_panel(fig, 114:360, 699, 459, 347/10000, "SSB", "Figure 5.1b"),
  population_panel(fig, 546:735, 701, 893, 331/18, "recruitment", "Figure 5.1c"))

# Table 5.1 separates fixed and estimated parameters.
stopifnot(abs(mean(tail(harvest$value, 5)) - 242) < 5)
inputs <- rbind(harvest, indices,
  input("biology", "maturity_at_age", "proportion", c(0, .65, 1, 1), "proportion",
    ref("Table 5.1 p. 66"), age = 0:3, note = "Printed part of maturity vector. Fully mature thereafter."))
inputs$year_basis[!is.na(inputs$year)] <- "calendar_year"
assumptions <- rbind(
  setting("model", "region", "Combined Moreton and Fraser regions, 1945-2017.", ref("Section 5 and Table 5.1")),
  setting("biology", "weight_kg", "4.456e-5 * fork_length_cm^2.7952", ref("Table 5.1")),
  setting("biology", "growth", "Individual von Bertalanffy growth. Age zero is the middle of the first full year.", ref("Section 4 and Table 5.1")),
  setting("biology", "maturity", "Fixed at age. Full maturity from age 2+.", ref("Table 5.1")),
  setting("catch", "discard_mortality", "0.30", ref("Section 1.2.4")),
  setting("catch", "age_data", "Age conditional on size in sampled catches.", ref("Section 4 p. 56")),
  setting("index", "CPUE", "Standardised commercial rates. Poisson GLM with square-root transformation.", ref("Figure 3.2")),
  setting("mortality", "M", "Estimated constant annual rate.", ref("Table 5.1")),
  setting("catch", "fixed_widths_cm", "Gillnet and tunnel vulnerability widths 1 cm. Legal size width 1.5 cm.", ref("Table 5.1")),
  setting("biology", "initial_mean_length_cm", "7.5", ref("Table 5.1"))
)
parameters <- out("parameter",
  c("length_age_zero_sd", "asymptotic_length", "asymptotic_length_sd", "von_bertalanffy_K",
    "log_unfished_recruitment", "recruitment_compensation", "natural_mortality",
    "line_L50", "gillnet_L50", "tunnel_L50", "line_width"),
  c(5.65,33.63,5.72,.0824,16.735,2.53,.295,20.89,19.21,19.14,1.93),
  c(rep("cm FL", 3), "per year", "natural log fish", "ratio", rep("per year", 1), rep("cm FL", 4)),
  ref("Table 5.1 p. 66"), note = "Estimated parameters only, combined Moreton and Fraser.")
outputs <- rbind(population, parameters)

records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                inputs = inputs, outputs = outputs)
for (name in names(records)) {
  path <- file.path("database", paste0(name, ".csv"))
  stopifnot(identical(names(records[[name]]), names(read.csv(text = readLines(path, n = 1L)))))
}
print(vapply(records, nrow, integer(1)))
if ("--write" %in% commandArgs(TRUE)) {
  stopifnot(!stock %in% read.csv("database/stocks.csv")$stock_id,
            !id %in% read.csv("database/assessments.csv")$assessment_id)
  for (name in names(records)) {
    write.table(records[[name]], file.path("database", paste0(name, ".csv")), sep = ",",
                qmethod = "double", row.names = FALSE, col.names = FALSE, na = "", append = TRUE)
  }
}

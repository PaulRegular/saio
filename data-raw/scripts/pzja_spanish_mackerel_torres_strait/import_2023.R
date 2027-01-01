# Run at the repository root with the two cached PZJA sources.
stock <- "pzja_spanish_mackerel_torres_strait"
id <- paste0(stock, "_2023")
manifest <- read.csv("data-raw/provenance/pzja_spanish_mackerel_torres_strait_2023/sources.csv")
paths <- file.path("source_cache", stock, id, manifest$file)
for (i in seq_len(nrow(manifest))) {
  bytes <- readBin(paths[i], "raw", n = manifest$bytes[i])
  stopifnot(file.size(paths[i]) == manifest$bytes[i],
            digest::digest(bytes, algo = "sha256", serialize = FALSE) == manifest$sha256[i])
}
report <- paths[1]
pages <- pdftools::pdf_text(report)
lines <- function(page) strsplit(pages[page], "\n")[[1]]
ref <- function(location) paste("Torres Strait Spanish mackerel Year Three Report (to June 2023)", location)

stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "PZJA",
  authority_stock_id = "Torres Strait Spanish Mackerel Fishery",
  scientific_name = "Scomberomorus commerson", common_name = "Torres Strait Spanish mackerel",
  area = "Torres Strait", region = "Torres Strait, Australia", ocean = "Southwest Pacific",
  notes = "Protected Zone Joint Authority. Separate from the Australian east coast assessment.")
assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = 2023,
  terminal_year = 2023, estimate_terminal_year = 2023, assessment_type = "full_assessment",
  model_family = "Stock Synthesis", model_version = "3.30.22", is_current = TRUE, is_applied = TRUE,
  framework_year = NA, assessment_url = manifest$url[1], framework_url = NA,
  data_url = manifest$url[1], model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = "Year Three Report. Analyses 1-12 used for advice. FFRAG 17 paragraphs 54-56 confirm use for 2025-26. Years end 30 June.")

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

assumptions <- rbind(
  setting("model", "advice_ensemble", "SS analyses 1-12. Median with 95% confidence limits.", ref("Section 2.6 and Figure 3.7")),
  setting("model", "year", "July-June, labelled by ending year. Single area and two sexes.", ref("Sections 2.1 and 2.6")),
  setting("mortality", "M", "Constant across ages and sexes. Annual rates 0.30, 0.35, 0.40 repeated four times in analysis order.", ref("Tables 2.5, 3.1 and 3.2")),
  setting("catch", "IUU", "Full reconstruction for 1-3 and 7-9. Half reconstruction for 4-6 and 10-12.", ref("Tables 2.5, 3.1 and 3.2")),
  setting("index", "coral_trout_targeting", "Excluded in 1-6 and included in 7-12.", ref("Figure 3.3 and Table 2.5"), survey = "Sunset"),
  setting("catch", "age_composition", "Conditional ages by sex and length. Marginal age frequencies are diagnostics.", ref("Section 2.4 and Figure 3.5")),
  setting("biology", "ageing_error", "Linear SD by age, zero bias. Matrices 1-3 for pre-2020, 2020, post-2020.", ref("Appendix C.5")),
  setting("biology", "growth", "By sex, linear from zero to age 2 then von Bertalanffy.", ref("Section 2.6")),
  setting("biology", "weight_kg", "Fork length L in cm. Female 6.61171184885004e-06 L^3.04037846719918. Male 9.88525584542126e-06 L^2.94861272363958.", ref("Equation 2.4")),
  setting("biology", "female_maturity", "Zero before age 2, then 1/(1+exp(-0.128009163338326*(FL_cm-80.9))).", ref("Section 2.5.2 and equation 2.5")),
  setting("biology", "fecundity", "Stage 6 gonad weight in kg, 1.37352543388325e-08 FL_cm^3.7019.", ref("Equation 2.6 and Table C.14")),
  setting("recruitment", "relationship", "Beverton-Holt, estimated steepness and R0.", ref("Section 2.6 and Tables 3.1-3.2")),
  setting("recruitment", "deviations", "1990-2021, sigma 0.33.", ref("Section 2.6"))
)

# Read only the centres of the filled black symbols in Figure 3.3.
fig <- suppressMessages(pdftools::pdf_render_page(report, 40, dpi = 100, numeric = TRUE))
read_index <- function(first) {
  x <- round(first + (0:33) * 7.76)
  vapply(x, function(i) {
    dot <- which(rowSums(fig[145:374, i + (-3:3), 1] < .40) >= 4) + 144
    stopifnot(length(dot) > 0, diff(range(dot)) < 7)
    round((442 - median(dot)) * 40/302, 1)
  }, 0)
}
index <- c(read_index(150), read_index(455))

# Table C.1 gives reported total harvest before alternative IUU assumptions.
harvest <- read.table(text = grep("^ +[12][0-9]{3} +[12][0-9]{3}-", lines(92), value = TRUE),
  col.names = c("year", "financial", "TIB", "traditional", "Sunset", "recreational", "charter", "PNG", "total"))
errors <- input("biology", "ageing_error_sd", "age_error_sd",
  c(.2557, .8062, .2287, .2987, .2618, .4453), "years", ref("Table C.5"),
  age = rep(c(1, 13), 3), note = paste(rep(c("Pre 2020", "2020", "Post 2020"), each = 2),
  "linear SD. Estimated SE =", c(.01, .0636, .0243, .0768, .018, .0768), "years."))
errors$age_error <- rep(1:3, each = 2)
inputs <- rbind(
  input("catch", "total_biomass", "biomass", harvest$total, "tonnes", ref("Table C.1 p. 75"),
    year = harvest$year, fleet = "Combined",
    note = "Printed totals before alternative IUU additions. Only reported years. Fiscal year ending 30 June."),
  input("index", "relative_abundance_index", "index_scale", index, "fish per operation-day",
    ref("Figure 3.3 p. 23"), year = 1990:2023, survey = rep(c("Sunset without CT", "Sunset with CT"), each = 34),
    origin = "digitized", change = "Black point centres at 100 dpi, nearest 0.1 fish per operation-day.",
    note = "Alternative standardisations of one CPUE index, without (1-6) or with (7-12) coral trout targeting."),
  input("biology", "maturity_at_age", "proportion", 0, "proportion", ref("Section 2.5.2 p. 12"),
    age = 0:1, sex = "F", origin = "official_document", note = "Maturity from age 2 is length dependent."),
  errors
)

# Tables 3.1 and 3.2 report estimates and SEs, six analyses per table.
par_names <- c("R0 millions fish", "h", "L50", "L95 width", "LminF", "LmaxF", "KF",
               "CVyoungF", "CVoldF", "LminM", "LmaxM", "KM", "CVyoungM", "CVoldM")
measures <- c("unfished_recruitment", "steepness", "selectivity_L50", "selectivity_L95_width",
              rep(c("length_at_age_2", "length_at_max_age", "von_bertalanffy_K",
                    "growth_cv_age_2", "growth_cv_max_age"), 2))
units <- c("million fish", "ratio", "cm FL", "cm FL",
           rep(c("cm FL", "cm FL", "per year", "ratio", "ratio"), 2))
sex <- c(rep(NA, 4), rep(c("F", "M"), each = 5))
parameters <- do.call(rbind, lapply(seq_along(par_names), function(i) {
  x <- unlist(lapply(45:46, function(p) {
    label <- par_names[i]
    line <- trimws(grep(paste0("^ *", label, " +[0-9]"), lines(p), value = TRUE))
    z <- scan(text = gsub("[()]", " ", substring(line, nchar(label) + 1)), quiet = TRUE)
    stopifnot(length(z) == 12L)
    z
  }))
  out("parameter", measures[i], x[seq(1, 23, 2)], units[i],
      ref(paste("Tables 3.1 and 3.2,", par_names[i])), sex = sex[i],
      se = x[seq(2, 24, 2)], scenario = paste0("analysis_", 1:12))
}))


# Figure 3.7 is the ensemble used for advice. Figure 3.11 is exploratory.
# At 144 dpi the 1940 and 2025 ticks are at columns 227 and 1022.
# The 0 and 1 ticks are at rows 636 and 173. Read the thin black curve
# and grey 95% band. Grid lines are lighter than the ribbon.
fig <- suppressMessages(pdftools::pdf_render_page(report, 47, dpi = 144, numeric = TRUE))
rates <- t(vapply(1941:2023, function(year) {
  x <- max(237, min(1001, round(227 + (year-1940) * 795/85)))
  band <- fig[160:621,x + (-1:1),1:3]
  # Omit the text labels and coloured 20% and 48% reference lines.
  if (year < 1963) band[195:462,,] <- 1
  opaque <- apply(band,c(1,2),max) - apply(band,c(1,2),min) > .04
  for (k in 1:3) band[,,k][opaque] <- 1
  line <- which(rowSums(apply(band, c(1,2), max) < .58) >= 1) + 159
  shade <- which(rowSums(apply(band, c(1,2), max) < .89) >= 2) + 159
  if (!length(shade) || !length(line)) return(rep(NA_real_,3))
  vals <- c(median(line), max(shade), min(shade))
  (636 - vals) / 463 * 100
}, numeric(3)))

# Keep terminal estimates at published precision. The first years of the
# confidence band overlap the curve and cannot be separated reliably.
stopifnot(!anyNA(rates), max(abs(rates[83, ] - c(41, 21, 61))) < 1.5)
rates[1:4, 2:3] <- NA
rates <- round(rates)
outputs <- rbind(parameters,
  out("biomass", "spawning_egg_production_ratio", rates[1:82, 1], "percent",
      ref("Figure 3.7 p. 30"), year = 1941:2022, lwr = rates[1:82, 2], upr = rates[1:82, 3],
      origin = "digitized", scenario = "analyses_1_12",
      note = "Median and 95% confidence band relative to 1941. Nearest percentage point. Early limits obscured."),
  out("biomass", "spawning_egg_production_ratio", 41, "percent", ref("Table 1"),
      year = 2023, lwr = 21, upr = 61, scenario = "analyses_1_12",
      note = "Median and 95% confidence limits relative to 1941."))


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

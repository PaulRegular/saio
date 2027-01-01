# Run at the SAIO root. The PDF must match the source manifest.
stock <- "qld_tailor_east_coast"
id <- "qld_tailor_east_coast_2020"
manifest <- read.csv("data-raw/provenance/qld_tailor_east_coast_2020/sources.csv")
report <- file.path("source_cache", stock, id, manifest$file)
bytes <- readBin(report, "raw", n = manifest$bytes)
stopifnot(file.size(report) == manifest$bytes,
          digest::digest(bytes, algo = "sha256", serialize = FALSE) == manifest$sha256)
pages <- pdftools::pdf_text(report)
lines <- function(page) strsplit(pages[page], "\n")[[1]]
ref <- function(location) paste("Queensland DAF East coast tailor (2020)", location)
stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "Queensland DAF",
  authority_stock_id = "East coast tailor", scientific_name = "Pomatomus saltatrix",
  common_name = "East coast tailor", area = "Australian east coast, Queensland and New South Wales",
  region = "Eastern Australia", ocean = "Southwest Pacific",
  notes = "Assessment unit defined in the Queensland report.")
assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = 2020,
  terminal_year = 2019, estimate_terminal_year = 2019, assessment_type = "full_assessment",
  model_family = "SAIGE", model_version = NA, is_current = TRUE, is_applied = TRUE,
  framework_year = NA, assessment_url = manifest$url, framework_url = NA,
  data_url = manifest$url, model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = "Queensland and New South Wales. Published reconstruction, CPUE and age summaries. Full age-at-length arrays absent.")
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


assumptions <- rbind(
  setting("model", "year", "Calendar years 1945-2019. Warm-up harvest held at 1945 level.", ref("Sections 2 and 3.2.3")),
  setting("catch", "fishing", "Mid-year pulse. Line discard mortality 30%.", ref("Sections 2.4.4 and 2.5")),
  setting("index", "timing", "CPUE proportional to mid-season exploitable biomass.", ref("Section 3.1.2")),
  setting("index", "mapping", "QLD gillnet, NSW net, NSW line and QLD fishing club inform QLD commercial, NSW commercial, NSW recreational and QLD recreational, respectively.", ref("Section 3.1.2")),
  setting("biology", "fork_length_cm", "0.896 * total_length_cm - 0.1178", ref("Equation 2.3")),
  setting("biology", "weight_kg", "1.203e-5 * fork_length_cm^3.01", ref("Equation 2.5")),
  setting("biology", "fecundity", "Proportional to weight. Mature in second year.", ref("Section 2.4.6")),
  setting("biology", "growth", "Individual von Bertalanffy trajectories. Mean length at age zero 4 cm and mean at highest model age 55 cm.", ref("Section 2.5 and Table 3.1")),
  setting("mortality", "M", "Estimated, constant across ages and sizes.", ref("Section 2.5 and Table 3.1")),
  setting("recruitment", "compensation_ratio", "6", ref("Table 3.1"))
)


# Figure 3.3. Coloured bars span 1945-2019 and the 0 to 600 tonne
# ticks span 102 pixels at 100 dpi. Render at three times that resolution.
fig <- render(30, 300)
fleets <- c("NSW commercial", "NSW recreational", "QLD commercial", "QLD recreational")
harvest <- do.call(rbind, lapply(seq_along(fleets), function(i) {
  y <- c(274, 412, 550, 688)[i] * 3
  values <- vapply(0:74, function(j) {
    x <- round(3 * (170 + j * 523/74))
    rows <- (y-316):(y+2)
    hits <- rows[fig[rows, x, 3] - fig[rows, x, 2] > .15]
    stopifnot(length(hits) >= 2)
    round(length(hits) * 600/306)
  }, 0)
  input("catch", "total_biomass", "biomass", values, "tonnes", ref("Figure 3.3 p. 17"),
        year = 1945:2019, fleet = fleets[i], origin = "digitized",
        change = "Bar extent in the 300 dpi rendering. Resolution about 2 t.",
        note = "Reconstructed retained harvest. Includes estimated and adjusted years.")
}))

# Figures 3.4-3.5. Find centres of the black points and ignore interval lines.
fig <- render(31)
cpue <- function(years, label, rows, zero, scale, relative = FALSE) {
  x <- if (relative) 157 + (years-1954)*539/47 else 162 + (years-1988)*534/31
  value <- vapply(round(x), function(col) {
    dot <- rows[rowSums(fig[rows, col + (-4:4), 1] < .4) >= 6]
    stopifnot(length(dot) > 0, diff(range(dot)) <= 8)
    round((zero - median(dot)) / scale, if (relative) 2 else 1)
  }, 0)
  input("index", "relative_biomass_index", "index_scale", value,
        if (relative) "relative" else "kg per fisher day",
        ref(if (relative) "Figure 3.5 p. 19" else "Figure 3.4 p. 18"),
        survey = label, year = years, origin = "digitized",
        change = "Black point centres at 100 dpi.", note = "Standardised fishery CPUE. Mid-season exploitable biomass.")
}
indices <- rbind(
  cpue(1988:2019, "Queensland gillnet", 176:334, 369, 190/40),
  cpue(2010:2019, "New South Wales net", 418:491, 605, 166/6),
  cpue(2010:2019, "New South Wales line", 645:773, 842, 195/40))
fig <- render(32)
indices <- rbind(indices, cpue(setdiff(1954:2001, 1958), "Queensland fishing club", 219:367, 369, 211/5, TRUE))

# Figures 3.6-3.7. Remove coloured reference lines, then read the
# black curve and outer edges of the grey 95% envelope at each year.
fig <- render(34)
trajectory <- function(rows, left, right, zero, scale) {
  t(vapply(round(seq(left, right, length.out = 75)), function(x) {
    rgb <- fig[rows, x, 1:3]
    grey <- apply(rgb, 1, max) - apply(rgb, 1, min) < .05
    ink <- rows[grey & rgb[,1] < .63]
    shade <- rows[grey & rgb[,1] < .87]
    stopifnot(length(ink) > 0, length(shade) > 0)
    round((zero - c(median(ink), max(shade), min(shade))) / scale, 2)
  }, numeric(3)))
}
ssb <- trajectory(155:435, 165, 696, 444, 239)
rec <- trajectory(687:965, 165, 696, 975, 123.5)


# Table 3.2 sector values supersede rounded bar heights. Retain the
# one-tonne rounding discrepancy with the published total of 204 tonnes.
terminal <- harvest$year == 2019
printed <- c(52, 49, 45, 57)
stopifnot(max(abs(harvest$value[terminal] - printed)) <= 2, abs(ssb[75,1] - .51) <= .01)
harvest$value[terminal] <- printed
harvest$source_type[terminal] <- "official_table"
harvest$source_reference[terminal] <- ref("Table 3.2 p. 22")
harvest$transformation[terminal] <- NA
harvest$notes[terminal] <- "Rounded sector totals sum to 203 t. Published combined total 204 t."
inputs <- rbind(harvest, indices,
  input("biology", "maturity_at_age", "proportion", c(0, rep(1, 6)), "proportion",
    ref("Section 2.4.6 and Appendix B"), age = 0:6, origin = "official_document",
    note = "Model ages, final age 6+. First age combines monitoring groups 0 and 1."))
inputs$year_basis[!is.na(inputs$year)] <- "calendar_year"

rd <- read.table(text = grep("^ +[12][0-9]{3} +[-0-9]", c(lines(54), lines(55)), value = TRUE))
stopifnot(identical(rd$V1, 1954:2018))
par <- out("parameter", c("length_age_zero_sd", "asymptotic_length_sd", "von_bertalanffy_K",
    "log_virgin_recruitment", "natural_mortality", rep(c("vulnerability_L50", "vulnerability_L95_width"), 2)),
    c(10.22, 11.12, .49, 16.85, 1.31, 30.2, 2.55, 35.27, 10.1),
    c("cm FL", "cm FL", "per year", "natural log fish", "per year", rep("cm FL", 4)),
    ref("Table 3.1 p. 20"), lwr = c(10.19,10.84,.48,16.71,1.25,30.02,2.31,34.98,9.62),
    upr = c(10.32,11.5,.50,17.01,1.37,30.37,2.82,35.56,10.57),
    note = "MCMC median and 2.5 and 97.5 percentiles.")
par$fleet[6:9] <- rep(c("Line", "Gillnet"), each = 2)
outputs <- rbind(par,
  out("parameter", "recruitment_deviation", rd$V2, "model scale", ref("Table D.1"),
    year = rd$V1, lwr = rd$V3, upr = rd$V4, note = "MCMC median and 2.5 and 97.5 percentiles."),
  out("biomass", "spawning_biomass_ratio", ssb[1:74,1], "ratio", ref("Figure 3.6 p. 21"),
    year = 1945:2018, lwr = ssb[1:74,2], upr = ssb[1:74,3], origin = "digitized",
    note = "Relative to virgin spawning biomass. Figure estimate and 95% interval to 0.01."),
  out("biomass", "spawning_biomass_ratio", .51, "ratio", ref("Table 3.2 and Figure 3.6"),
    year = 2019, note = "Published 51% divided by 100. Relative to virgin spawning biomass."),
  out("recruitment", "recruitment_ratio", rec[,1], "ratio", ref("Figure 3.7 p. 21"),
    year = 1945:2019, lwr = rec[,2], upr = rec[,3], origin = "digitized",
    note = "Relative to virgin recruitment. Median and 95% interval to 0.01."))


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

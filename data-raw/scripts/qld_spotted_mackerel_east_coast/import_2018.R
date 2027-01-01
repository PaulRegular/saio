# Run at the SAIO root. The PDF must match the source manifest.
stock <- "qld_spotted_mackerel_east_coast"
id <- "qld_spotted_mackerel_east_coast_2018"
manifest <- read.csv("data-raw/provenance/qld_spotted_mackerel_east_coast_2018/sources.csv")
report <- file.path("source_cache", stock, id, manifest$file)
bytes <- readBin(report, "raw", n = manifest$bytes)
stopifnot(file.size(report) == manifest$bytes,
          digest::digest(bytes, algo = "sha256", serialize = FALSE) == manifest$sha256)
pages <- pdftools::pdf_text(report)
lines <- function(page) strsplit(pages[page], "\n")[[1]]
ref <- function(location) paste("Queensland DAF East coast spotted mackerel (2018)", location)
stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "Queensland DAF",
  authority_stock_id = "East coast spotted mackerel", scientific_name = "Scomberomorus munroi",
  common_name = "East coast spotted mackerel", area = "Australian east coast, Queensland and New South Wales",
  region = "Eastern Australia", ocean = "Southwest Pacific",
  notes = "Assessment unit defined in the Queensland report.")
assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = 2018,
  terminal_year = 2017, estimate_terminal_year = 2017, assessment_type = "full_assessment",
  model_family = "Age-structured population model", model_version = NA, is_current = TRUE, is_applied = TRUE,
  framework_year = NA, assessment_url = manifest$url, framework_url = NA,
  data_url = manifest$url, model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = "Fishing years end June. Table 4 flags nine successful MCMC analyses. Reported Queensland commercial harvest is not total catch.")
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


# Figure 8. The 0-0.6 interval spans 26 points at 100 dpi in all 24
# panels. Render three times larger and measure the grey bar height.
fig <- render(24, 300)
ages <- expand.grid(age = 0:7, year = 2006:2017, fleet = c("Commercial line", "Recreational"),
                    stringsAsFactors = FALSE)
ages$value <- mapply(function(year, age, fleet) {
  x <- round(3 * (if (fleet == "Commercial line") 163.5 else 438.5) + age * if (fleet == "Commercial line") 63.1 else 69.5)
  y <- round(3 * (417 + (year - 2006) * 43.3))
  rows <- (y - 104):min(y + 3, 2680)
  strip <- fig[rows, x + (-19:19), 1]
  n <- sum(rowSums(strip > .23 & strip < .65) >= 37)
  round(n/130, 2)
}, ages$year, ages$age, ages$fleet)

# Figure 7. Keep each standardisation distinct. Where the coloured
# traces obscure one another, leave the unresolved point out.
fig <- render(23, 200)
indices <- list()
for (adj in c(FALSE, TRUE)) {
  rows <- if (adj) 785:1090 else 290:639
  zero <- if (adj) 1126 else 652
  for (curve in c("none", "half", "full")) {
    values <- vapply(round(seq(314, 1412, length.out = 28)), function(x) {
      rgb <- fig[rows,x,1:3]
      sel <- switch(curve, none = apply(rgb,1,max) < .28,
        half = rgb[,3] - rgb[,1] > .55, full = rgb[,1] - rgb[,3] > .55)
      if (!any(sel)) return(NA_real_)
      round((zero-median(rows[sel])) / 188.6, 2)
    }, 0)
    use <- is.finite(values)
    label <- paste("Commercial line, probability", if (adj) "adjusted" else "unadjusted",
                   "fishing power", curve)
    indices[[label]] <- input("index", "relative_abundance_index", "index_scale",
      values[use], "relative", ref("Figure 7 p. 18"), year = (1990:2017)[use],
      survey = label, origin = "digitized", change = "Line centres at 200 dpi to 0.01.",
      note = "Alternative standardisation of one CPUE series. Obscured values omitted.")
  }
}
index <- do.call(rbind, indices)

# Do not encode obscured or unresolved bars as zero.
stopifnot(max(abs(xtabs(value ~ year + fleet, ages)-1)) < .055)
seen <- subset(ages, value > 0)
catch <- read.table(text = grep("^ +[12][0-9]{3} +[0-9]", lines(42), value = TRUE))
stopifnot(identical(catch$V1, 1989:2017), max(abs(catch$V2+catch$V4-catch$V5)) < .02)
inputs <- rbind(
  input("catch", "total_biomass", "biomass", catch$V5, "tonnes", ref("Table 5 p. 37"),
        year = catch$V1, fleet = "Queensland commercial",
        note = "Recorded plus allocated unspecified harvest. Not a coastwide or all-sector total."),
  input("catch", "proportion_at_age", "proportion_numbers", seen$value, "proportion",
        ref("Figure 8 p. 19"), year = seen$year, age = seen$age, fleet = seen$fleet,
        origin = "digitized", change = "Visible grey bars only, nearest 0.01, no renormalisation.",
        note = "Retained catches. Incomplete ages, no reliable bars beyond 7. Year ends 30 June."),
  index)

design <- read.table(text = grep("^ +[0-9]+ +[0-9] +[01] +[012] ", lines(28), value = TRUE))
ok <- design[design$V9 == "Yes", ]
stopifnot(identical(ok$V1, c(3:5, 10:12, 15:17)), all(ok$V6 == .57))
assumptions <- rbind(
  setting("model", "time", "1961-2017. July-June labelled by ending year. Age 0 to 10.", ref("Scope and Table 7")),
  setting("catch", "age_compositions", "Commercial line, recreational or both depending on analysis. Common vulnerability.", ref("Section 5.4 and Table 3")),
  setting("catch", "recreational", "Retained fish and half the non-retained fish.", ref("Table 3")),
  setting("index", "CPUE", "Six alternatives combine probability adjustment and fishing power. One index per analysis.", ref("Figure 7 and Table 3")),
  setting("biology", "growth", "Sex-specific von Bertalanffy with age at zero fixed at zero.", ref("Section 5.4 and Table 7")),
  setting("biology", "maturity", "Begg et al. (2005) length logistic. Annual reproductive output based on mature female egg production.", ref("Table 7")),
  setting("mortality", "natural_mortality", "0.42 or 0.57 per year. All nine successful chains use 0.57.", ref("Table 4")),
  setting("model", paste0("analysis_", ok$V1),
          sprintf("CPUE %s, hyper-stability %s, fishing power %s, recreational effort %s, M %.2f, r %.2f, historical harvest %s.",
            ok$V2, ok$V3, ok$V4, ok$V5, ok$V6, ok$V7, ok$V8), ref("Table 4 scenario codes"))
)

# Median lines of Figure 12 boxplots. Coordinates in a 100 dpi rendering.
panel <- function(type, measure, pixels, zero, scale, part) {
  out(type, measure, round((zero-pixels)/scale, 2), "ratio",
      ref(paste("Figure 12 p. 24 panel", part)), year = 2017, origin = "digitized",
      scenario = paste0("analysis_", ok$V1),
      note = "MCMC median in 2017 relative to 1961. Read at 100 dpi, approximate resolution 0.01.")
}
outputs <- rbind(
  panel("biomass", "spawning_egg_production_ratio", c(487,466,463,481,460,455,476,458,448), 550.5,159,"a"),
  panel("biomass", "exploitable_biomass_ratio", c(493,473,469,488,468,462,482,464,454), 550.5,159,"b"),
  panel("recruitment", "age_zero_recruitment_ratio", c(714,700,700,706,695,694,705,696,691), 757.5,73.5,"c"))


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

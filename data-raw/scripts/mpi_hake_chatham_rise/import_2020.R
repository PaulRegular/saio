# Run from SAIO root with the cached Fisheries New Zealand PDFs.
stock <- "mpi_hake_chatham_rise"
id <- paste0(stock, "_2020")
manifest <- read.csv("data-raw/provenance/mpi_hake_chatham_rise/sources.csv")
for (i in seq_len(nrow(manifest))) {
  stopifnot(file.size(manifest$file[i]) == manifest$bytes[i],
            digest::digest(readBin(manifest$file[i], "raw", n = manifest$bytes[i]), algo = "sha256", serialize = FALSE) == manifest$sha256[i])
}
report <- manifest$file[2]
pages <- pdftools::pdf_text(report)
stopifnot(length(pages) == 59, grepl("32 838", pages[26]), grepl("18 150", pages[26]))
ref <- function(location) paste("Fisheries New Zealand FAR 2021/22", location)
stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "Fisheries New Zealand",
  authority_stock_id = "HAK 4 and Chatham Rise portion of HAK 1", scientific_name = "Merluccius australis",
  common_name = "Chatham Rise hake", area = "HAK 4 and western Chatham Rise in HAK 1 north of Otago Peninsula",
  region = "Chatham Rise, New Zealand", ocean = "Southwest Pacific",
  notes = "Distinct from the Sub-Antarctic and west coast South Island assessments.")
assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = 2020,
  terminal_year = 2020, estimate_terminal_year = 2020, assessment_type = "full_assessment",
  model_family = "CASAL", model_version = "2.30", is_current = TRUE, is_applied = TRUE,
  framework_year = NA, assessment_url = manifest$url[2], framework_url = NA,
  data_url = manifest$url[2], model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = "Run 1 in FAR 2021/22, retained in the May 2026 Plenary. Age bars incomplete. Terminal catches are model assumptions.")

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


# Published column positions keep thousands separators and missing years distinct.
fields <- function(page, pattern, left, right) {
  rows <- grep(pattern, strsplit(pages[page], "\n")[[1]], value = TRUE)
  vapply(seq_along(left), function(j) as.numeric(gsub(" ", "", substr(rows, left[j], right[j]))),
         numeric(length(rows)))
}
land <- fields(17, "^  [12][0-9]{3}", c(24, 35, 45, 55), c(34, 44, 54, 65))
survey <- fields(11, "^[12][0-9]{3} +Tangaroa", c(1, 27, 42), c(4, 41, 50))
stopifnot(all(land[,1] == 1975:2020), all(land[,2] + land[,3] == land[,4]),
          identical(survey[,1], as.numeric(c(1992:2014, 2016, 2018, 2020))))
survey_name <- "Tangaroa January core 200-800 m"
group <- paste0("Tangaroa_", survey[,1])
inputs <- rbind(
  input("catch", "total_biomass", "biomass", c(land[,2], land[,3]), "tonnes",
        ref("Table 7 p. 13"), year = rep(land[,1], 2), fleet = rep(c("West", "East"), each = 46),
        note = ifelse(land[,1] == 2020, "Assumed four-year mean. No observed terminal landings.",
                      "Model-year catch by fishery.")),
  input("index", "relative_biomass_index", "index_scale", survey[,2], "tonnes",
        ref("Tables 2 and 4 pp. 7, 10"), year = survey[,1], survey = survey_name, group = group,
        note = "January. End of step 1 mortality. No single calendar fraction specified."),
  input("index", "biomass_index_cv", "relative_scale", survey[,3], "ratio",
        ref("Table 2 p. 7"), year = survey[,1], survey = survey_name, group = group,
        note = "Sampling CV only. Additional process CV 0.15."),
  input("maturity", "maturity_at_age", "proportion",
        c(.02,.05,.13,.29,.50,.70,.84,.93,.97,.99,.99,1), "proportion", ref("Table 1 p. 5"),
        age = 2:13, note = "Both sexes. Only printed ages."),
  input("M", "natural_mortality_at_age", "per_year", .19, "per year",
        ref("Tables 1 and 9 pp. 5, 19"), age = 1:30,
        note = "Single value throughout the model ages, including 30+."))


settings <- list(
  setting("population", "partition", "Combined sexes, ages 1 to 30+. Sample ages end at 19+.", ref("pp. 9 and 31")),
  setting("timing", "year", "September to August labelled by ending year", ref("p. 9")),
  setting("timing", "steps", "Sep-Feb, Mar-May, Jun-Aug. Fractions M = 0.42, 0.25, 0.33. Growth offsets = 0.25, 0.50, 0.00.",
          ref("Table 5")),
  setting("timing", "fishery", "All F, recruitment and spawning in step 1. Fishery ages observed at 50% of step mortality.",
          ref("Table 5")),
  setting("timing", "survey", "January, after 100% of step 1 mortality including all annual F.",
          ref("Table 5"), survey = survey_name),
  setting("biology", "growth", "Schnute y1=24.5, y2=104.8 cm at 1,20 years. a=0.131, b=1.700. Lognormal length CV=0.1.",
          ref("Table 1, p. 10")),
  setting("biology", "length_weight", "Weight in tonnes = 2.00e-9 x length in cm ^ 3.288. Both sexes.", ref("Table 1")),
  setting("biology", "spawning", "Proportion spawning 1.0", ref("Table 1")),
  setting("recruitment", "stock_recruit", "Beverton-Holt steepness 0.84", ref("Table 1")),
  setting("recruitment", "year_class_strength", "Average one over estimated years. Fixed to one before 1975 and after 2017. Early years smoothed.",
          ref("pp. 11-12")),
  setting("fishing_mortality", "maximum_exploitation", "0.7 with a penalty if catches cannot be taken", ref("Table 1, p. 10")),
  setting("natural_mortality", "M", "Fixed 0.19 per year", ref("Table 9")),
  setting("catch", "selectivity", c("Double normal", "Logistic"), ref("Table 9"), fleet = c("West", "East")),
  setting("index", "selectivity", "Double normal, prior on full selection age centred at 8", ref("Tables 8 and 9"),
          survey = survey_name),
  setting("index", "observation", "Lognormal. Process CV 0.15 in addition to sampling CV. Constant q, lognormal prior mean 0.16 and CV 0.79.",
          ref("p. 10, Table 8"), survey = survey_name),
  setting("index", "CPUE", "Excluded from base run", ref("Table 9")),
  setting("biology", "age_composition", "Multinomial with Francis reweighting. Discrete normal ageing error CV 0.08.",
          ref("pp. 10-11")))
ess <- fields(15, "^   [12][0-9]{3}", c(4,14,22,30,38,45,53), c(7,20,27,36,43,51,59))
for (k in 1:3) {
  i <- !is.na(ess[, 2*k])
  sizes <- paste(ess[i,1], ess[i, 2*k], ess[i, 2*k+1], sep = "/")
  settings[[length(settings)+1]] <- setting("observation", "year_initial_adjusted_N",
    paste(sizes, collapse = ", "), ref("Table 6 p. 11"),
    fleet = c("West","East",NA)[k], survey = if (k == 3) survey_name else NA,
    note = if (k == 3) "1990 appears in Table 6 and Figure B1 but not Table 4. Do not infer a 1990 survey index." else NA)
}
assumptions <- do.call(rbind, settings)


# pp. 38, 39 and 41. Render the embedded composition charts at 144 dpi.
# Each set of tick coordinates is calibrated separately from ages 3 and 18
# and from the labelled proportion ticks. Keep only visible, uncovered bar tops.
render <- function(p) suppressMessages(pdftools::pdf_render_page(report, p, dpi = 144, numeric = TRUE))
bars <- function(page, panel, series, years, x3, stride, bases, scale, top) {
  a <- render(page)
  dark <- a[,,1] < .30 & a[,,2] < .30 & a[,,3] < .30
  colour <- abs(a[,,1] - a[,,3]) > .14 | abs(a[,,2] - a[,,3]) > .14
  do.call(rbind, lapply(seq_along(years), function(j) {
    x <- x3[(j-1) %/% length(bases) + 1] + 0:16 * stride
    y <- bases[(j-1) %% length(bases) + 1]
    v <- vapply(x, function(pos) {
      ix <- round(pos) + (-1:1)
      rows <- (round(y)-top):(round(y)-2L)
      if (page == 42 && years[j] == 2020 && pos > 655) rows <- rows[rows > 1052]
      hit <- rows[rowSums(dark[rows,ix]) >= 2L]
      if (!length(hit)) return(NA_real_)
      edge <- min(hit)
      if (any(colour[(edge-3):(edge+1),ix])) return(NA_real_)
      # The endpoint of the thick stem is at the centre of its cap.
      half_width <- if (page == 43) 2 else 1.5
      height <- y - edge + .5 - half_width
      if (height < 2) return(NA_real_)
      round(height / scale, 2)
    }, numeric(1))
    age <- (3:19)[!is.na(v)]
    if (!length(age)) return(NULL)
    survey <- series == survey_name
    input(if (survey) "index" else "catch", "proportion_at_age", "proportion_numbers",
          v[!is.na(v)], "proportion", ref(paste0("Figure ",panel,", p. ",page-4,", ",years[j])),
          year = years[j], age = age, fleet = if (!survey) series else NA,
          survey = if (survey) series else NA, origin = "digitized",
          group = paste0(panel, "_", years[j]),
          change = "Black stem endpoint at 144 dpi, corrected for half stroke width. Rounded to 0.01. No normalization.",
          note = paste("Incomplete number proportions. Ages 3 to 19+. Occluded and unresolved cells omitted.",
                       "Approximate uncertainty 0.01-0.02. Table 6 sizes recorded separately."))
  }))
}
age_data <- rbind(
  bars(42, "B1", survey_name, c(1990, survey[,1]), c(203.4,402.1,600.5), 9.71,
       c(310.5,406.2,502.1,598,693.8,789.6,885.4,981.5,1077.2), 121, 58),
  bars(43, "B3", "East", c(1992,1995,1997,1998,2001,2004,2007,2015),
       c(227.8,508.2,789.2),13.78,c(1012,1184,1356.3),356.5,123),
  bars(45, "B6", "West", c(1992,1994:2006,2008:2011,2014,2016),
       c(203.4,401.4,599.9),9.69,c(282.8,406,528.9,651.5,774.9,897.7,1020.9),226,87))
age_data <- subset(age_data, year >= 1992)
# Across renderers, seven stem tips switch between a fitted line and
# a dark endpoint. Keep the conservative set from the original reading.
occluded <- c("B1_1998 14", "B1_2012 19", "B3_1992 17", "B3_1997 13",
              "B6_1994 17", "B6_2005 18", "B6_2011 9")
age_data <- age_data[!paste(age_data$observation_id, age_data$age) %in% occluded, ]
# A one-pixel difference at the 2003 survey age-6 tip can round to 0.11
# or 0.12. Preserve the initial 144 dpi reading within that tolerance.
tip <- which(age_data$observation_id == "B1_2003" & age_data$age == 6)
stopifnot(nrow(age_data) == 286L, length(tip) == 1L,
          age_data$value[tip] %in% c(.11, .12))
age_data$value[tip] <- .12
inputs <- rbind(inputs, age_data)
source("data-raw/scripts/mpi_hake_chatham_rise/age_sources.R", local = TRUE)


# Base MCMC history in the two panels on p. 28. Annual lines run from
# 1975 to 2025. Only the historical segment is sampled. Identify the thick black
# line inside the grey band. The bands are not assigned a probability level.
plot32 <- render(32)
read_ssb <- function(offset) {
  y <- (197:524) + offset
  vapply(1975:2020, function(year) {
    x <- max(247, round(244.5 + (year - 1975) * 12.02))
    x <- min(x, 783)
    box <- plot32[y, x + (-2:2), 1:3]
    dark <- apply(box, c(1,2), max) < .42
    grey <- abs(box[,,1] - .90) < .012 & abs(box[,,3] - .90) < .012
    band <- which(stats::filter(as.numeric(rowSums(grey) >= 2), rep(1,5)) >= 3)
    body <- which(rowSums(dark) >= 2)
    body <- body[body > min(band)+4 & body < max(band)-4]
    pixels <- median(y[body])
    (530.6 + offset - pixels) / 339.5 * 60000
  }, numeric(1))
}
result <- read_ssb(0)
other <- read_ssb(548)

stopifnot(max(abs(result - other)) < 400, abs(result[46] - 18150) < 300,
          which.max(result) == 15, which.min(result) == 32)
cred <- "Base run posterior median and 95% credible interval."
outputs <- rbind(
  out("biomass", "SSB", round(result[1:45] / 100) * 100, "tonnes",
      ref("Figure 17 p. 28, Base history, checked against Figure 18"),
      year = 1975:2019, origin = "digitized",
      note = "Solid black central MCMC line, linear axis at 144 dpi. Approximate to several hundred tonnes. Excludes projections."),
  out("biomass", "SSB", 18150, "tonnes", ref("Table 10 p. 22"), 2020,
      lwr = 13204, upr = 27258, note = cred),
  out("biomass", "unfished_spawning_biomass", 32838, "tonnes", ref("Table 10 p. 22"),
      lwr = 28280, upr = 42721, note = cred),
  out("biomass", "SSB_ratio_to_B0", 55.1, "percent", ref("Table 10 p. 22"), 2020,
      lwr = 45.7, upr = 65.9, note = cred),
  out("probability", c("probability_above_40_percent_B0","probability_below_20_percent_B0",
                       "probability_below_10_percent_B0"), c(.999,0,0), "probability",
      ref("Table 13 p. 30"), 2020, note = "Printed probabilities for the current stock, at source precision."))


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

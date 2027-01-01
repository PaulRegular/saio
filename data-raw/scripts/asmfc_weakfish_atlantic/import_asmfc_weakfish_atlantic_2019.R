# Run from the repository root. Add --write only to append a registered new candidate.
stock_id <- "asmfc_weakfish_atlantic"
assessment_id <- "asmfc_weakfish_atlantic_2019"
candidate_id <- "ASMFC:WEAKFISHATLC"
manifest <- read.csv(file.path("data-raw/provenance", assessment_id, "sources.csv"))
files <- file.path("source_cache", manifest$cache_folder, manifest$file)
stopifnot(all(file.size(files) == manifest$bytes),
          all(vapply(files, function(path) digest::digest(readBin(path, "raw", n = file.size(path)),
            serialize = FALSE, algo = "sha256"), character(1)) == tolower(manifest$sha256)))
names(files) <- manifest$file
url <- function(f) manifest$url[match(f, manifest$file)]
pdf <- readBin(files["update.pdf"], "raw", n = file.size(files["update.pdf"]))
pages <- pdftools::pdf_text(pdf)
stopifnot(grepl("October 2019", pages[1]), grepl("time-varying M", pages[23]),
          grepl("not accepted for management use",
                paste(readLines(files["status.html"], warn = FALSE), collapse = " ")))

stocks <- data.frame(
  stock_id, charbonneau_id = "", authority = "ASMFC", authority_stock_id = "Weakfish",
  scientific_name = "Cynoscion regalis", common_name = "Weakfish",
  area = "United States Atlantic coast, Massachusetts to Florida",
  region = "US Atlantic coast", ocean = "Northwest Atlantic",
  notes = "Single coastwide assessment despite possible substructure and hybridization in Florida. ASMFC 2019 section 1.0.")
assessments <- data.frame(
  assessment_id, stock_id, assessment_year = 2019L, terminal_year = 2017L,
  estimate_terminal_year = 2017L, assessment_type = "update",
  model_family = "Bayesian statistical catch-at-age", model_version = "M4, S1 (calibrated MRIP)",
  is_current = TRUE, is_applied = TRUE, framework_year = 2016L,
  assessment_url = url("update.pdf"), framework_url = url("benchmark.pdf"),
  data_url = "", model_url = "", repository_url = "",
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = paste("ASMFC retained the 2019 assessment after rejecting the 2025 update for management.",
                "The full catch and survey age matrices and biological schedules were not recovered.",
                "See data-raw/source_reviews/asmfc_weakfish_atlantic.md."))

years <- 1982:2017
ages <- 1:6
commercial <- "Commercial"
recreational <- "Recreational"

# Fixed column centres distinguish blank survey cells from reported values.
annual <- function(page, n, centres = NULL) {
  lines <- strsplit(pages[page], "\n", fixed = TRUE)[[1]]
  lines <- grep("^ *(19|20)[0-9]{2} +[0-9]", lines, value = TRUE)
  table <- t(vapply(lines, function(line) {
    pos <- gregexpr("[0-9,.]+", line)[[1]]
    vals <- as.numeric(gsub(",", "", regmatches(line, list(pos))[[1]], fixed = TRUE))
    if (is.null(centres)) return(vals)
    middle <- pos + (attr(pos, "match.length") - 1) / 2
    j <- vapply(middle, function(x) which.min(abs(centres - x)), integer(1))
    stopifnot(!anyDuplicated(j), all(abs(centres[j] - middle) < 4))
    out <- rep(NA_real_, n)
    out[j] <- vals
    out
  }, numeric(n)))
  stopifnot(nrow(table) == length(years), all(table[, 1] == years))
  unname(table[, -1, drop = FALSE])
}
catch <- annual(29, 5)
adult <- annual(36, 9, c(4, 16, 25, 36, 46, 56, 65, 74, 82))
juvenile <- annual(37, 9, c(4, 14, 25, 35, 45, 56, 67, 78, 88))
F_full <- annual(40, 4)
rates <- annual(41, 3)
N <- annual(42, 8)
SSB <- annual(43, 2)
stopifnot(all(colSums(!is.na(adult)) == c(28, 17, 16, 27, 30, 27, 11, 36)),
          all(colSums(!is.na(juvenile)) == c(36, 36, 30, 31, 36, 29, 30, 31)),
          all(abs(rates[, 2] - F_full[, 3] - rates[, 1]) < 0.011),
          all(abs(rowSums(N[, 1:6]) - N[, 7]) < 0.031))

# Read vector coordinates only from the checksum-pinned PDF. Objects refer to
# individual page streams. The object and command numbers are specific to this file.
stream <- function(object) {
  marker <- grepRaw(paste0("\n", object, " 0 obj\n"), pdf, fixed = TRUE)
  first <- grepRaw("\nstream\n", pdf, offset = marker, fixed = TRUE) + 8L
  last <- grepRaw("\nendstream", pdf, offset = first, fixed = TRUE) - 1L
  data <- rawToChar(memDecompress(pdf[first:last], "gzip"))
  strsplit(data, "\n", fixed = TRUE)[[1]]
}
xy <- function(commands) as.matrix(read.table(text = sub(" [ml]$", "", commands)))

# Dashed paths consist of filled rectangles. Ignore corners and read each
# straight dash along its long centre line at the adjacent year or age tick.
# Use only dashes from the incident segments. The horizontal top edge in
# Figure 25 also contains axis-aligned rectangles drawn with the re command.
dashed <- function(commands, x) {
  start <- grep(" m$", commands)
  start <- start[which(commands[start + 4L] == "h")]
  v <- xy(commands[as.vector(t(outer(start, 0:3, "+")))])
  a <- seq(1, nrow(v), 4)
  long <- v[a + 1, ] - v[a, ]
  other <- v[a + 2, ] - v[a + 1, ]
  use <- rowSums(long^2) < rowSums(other^2)
  long[use, ] <- other[use, ]
  centre <- (v[a, ] + v[a + 2, ]) / 2
  slope <- long[, 2] / long[, 1]
  horizontal <- grep(" re$", commands, value = TRUE)
  if (length(horizontal)) {
    rect <- as.matrix(read.table(text = sub(" re$", "", horizontal)))
    stopifnot(all(abs(rect[, 3]) > abs(rect[, 4])))
    centre <- rbind(centre, rect[, 1:2] + rect[, 3:4] / 2)
    slope <- c(slope, rep(0, nrow(rect)))
  }
  vapply(x, function(tick) {
    near <- abs(centre[, 1] - tick) < diff(x)[1] * 0.9
    y <- centre[near, 2] + slope[near] * (tick - centre[near, 1])
    stopifnot(length(y) >= 1L, all(is.finite(y)))
    median(y)
  }, numeric(1))
}

# Figure 23, p. 59. Points in the first seven solid paths follow the legend.
# The eighth, ChesMMAP, is dashed. Convert the 1980-2020 x-axis and the
# log10 y-axis (-4 to 3) in original path coordinates. The dashed path is
# already in page coordinates so it needs the additional scaling below.
fig23 <- stream(4626)
index_1 <- matrix(NA_real_, nrow = length(years), ncol = 8L)
paths <- c(835, 865, 895, 929, 961, 1000, 1020)
for (k in seq_along(paths)) {
  i <- paths[k]
  last <- min(which(fig23 == "S Q" & seq_along(fig23) > i)) - 1L
  path <- xy(fig23[i:last])
  y <- 1980 + (path[, 1] - 1074.67) * 40 / (4700.55 - 1074.67)
  stopifnot(all(abs(y - round(y)) < 0.001), all(diff(round(y)) == 1))
  index_1[match(round(y), years), k] <- signif(10^((-path[, 2] - 5163.67) * 7 / 1904.57 - 4), 3)
}
ches_x <- (1074.67 + (2002:2017 - 1980) / 40 * (4700.55 - 1074.67)) * 1.00098
ches_y <- dashed(fig23[1033:1552], ches_x) / 0.999021
index_1[years >= 2002, 8] <- signif(10^((ches_y - 5163.67) * 7 / 1904.57 - 4), 2)
index_1 <- index_1[, c(4, 6, 8, 2, 3, 1, 7, 5)]
stopifnot(identical(is.na(index_1), is.na(adult)),
          all(index_1 <= adult + 0.005, na.rm = TRUE))

# Posterior means and 95% credible limits, M4 panels only. The means are
# drawn with a transform, the dashed limits are in page coordinates.
posterior <- function(object, mean_line, lower, upper, base, height, top = 1, n = 36) {
  z <- stream(object)
  transform <- scan(text = sub("q (.+) cm", "\\1", z[mean_line - 1]), quiet = TRUE)
  m <- xy(z[mean_line + seq_len(n) - 1])
  x <- m[, 1] * transform[1]
  stopifnot(all(abs(diff(x) - mean(diff(x))) < 0.05))
  bounds <- function(first) {
    last <- min(which(z == "f" & seq_along(z) >= first))
    dashed(z[first:last], x)
  }
  values <- cbind(lo = bounds(lower), point = m[, 2] * transform[4], hi = bounds(upper))
  round((values - base) / height * top, 2)
}
sel_c <- posterior(4636, 2356, 2067, 2363, 4401.37, 1025.17, n = 6)
sel_r1 <- posterior(4646, 2290, 2021, 2297, 4547.86, 964.50, n = 6)
sel_r2 <- posterior(4646, 4979, 4667, 4986, 1568.70, 962.34, n = 6)
F_c <- posterior(4655, 7806, 7069, 7843, 4554.14, 962.148, 2)
F_r <- posterior(4655, 16513, 15575, 16550, 1578.16, 962.152)
# Figure 28's upper border is at 1.01. Use the actual tick at 1.
M <- posterior(4673, 1713, 1751, 2323, 5340.74, (7004.95 - 5344.51) * 0.999294)
stopifnot(all(F_c[, 2] == F_full[, 1]), all(F_r[, 2] == F_full[, 2]),
          all(M[, 2] == rates[, 1]))

# Table 1 reports mass. The catch likelihood uses numbers at age which
# cannot be recovered reliably from the overlapping symbols of Figure 5.
input <- function(type, measure, basis, value, unit, ref, notes,
                  year = years, age = NA_integer_, fleet = "", survey = "",
                  source = "official_table") {
  data.frame(assessment_id, type, measure, basis, fleet, survey, sex = "",
    region = "", season = "", year, year_basis = "calendar_year", age, value, unit,
    sampling_time = NA_real_, source_type = source, source_reference = ref,
    transformation = "none", notes, observation_id = "", length_bin = NA_real_,
    length_bin_lower = NA_real_, length_bin_upper = NA_real_, sample_size = NA_real_,
    age_error = NA_integer_, partition = NA_integer_, weight_bin = NA_real_)
}
removals <- input("catch", rep(c("landings_biomass", "discard_biomass"), each = 36),
  "biomass", as.vector(catch), "metric tons", "ASMFC 2019 Table 1 and sections 2.1-2.3",
  rep(c("Commercial landings.", "Commercial discards with 100% mortality.",
        "Calibrated MRIP harvest.", "Dead recreational releases. The 10% rate is already applied."), each = 36),
  fleet = rep(c(commercial, recreational), each = 72))

# Table 9 follows section 2.5 and Figure 6 in identifying the 2001-2017
# North Carolina series as PSIGNS. Program 195 is a separate YOY index.
adults <- c("SEAMAP", "NC PSIGNS", "ChesMMAP", "DE Bay 30 ft", "NJ Ocean Trawl",
            "NEFSC fall trawl", "NEAMAP", "MRIP HPUE")
young <- c("RI fall trawl", "CT LISTS", "NY Peconic Bay", "DE Bay 16 ft",
           "MD Coastal Bays", "VIMS juvenile trawl", "NC P195")
adult_units <- c("fish per tow", "gill net index", "trawl index", "fish per tow",
                 "trawl index", "fish per tow", "trawl index", "fish per trip")
young_units <- c("trawl index", "trawl index", "trawl index", "fish per tow",
                 "fish per tow", "fish per tow", "trawl index")
index_inputs <- function(mat, names, units, measure, ref, notes, digitized = FALSE) {
  at <- which(!is.na(mat), arr.ind = TRUE)
  j <- at[, 2]
  input("index", measure, "index_scale", mat[at], units[j],
    paste(ref, names[j]), notes,
    year = years[at[, 1]], age = if (digitized) 1L else NA_integer_,
    survey = names[j], source = if (digitized) "digitized" else "official_table")
}
inputs <- rbind(
  removals,
  index_inputs(adult, adults, adult_units, "relative_abundance_index",
    "ASMFC 2019 Table 9, section 2.5,",
    "Age 1+ in published index units. Includes the age-1 component. Not a separate likelihood term."),
  index_inputs(index_1, adults, adult_units, "numbers_at_age",
    "ASMFC 2019 p. 59 Figure 23, age-1 calibration series,",
    "Age 1 within Table 9. Vector path on log10 axis, three significant figures (two for dashed ChesMMAP).",
    digitized = TRUE),
  index_inputs(juvenile[, -1], young, young_units, "recruitment_index",
    "ASMFC 2019 Table 10, section 2.5,",
    "Individual young-of-year index, survey year. Composite excluded from the base run.")
)

output <- function(type, measure, value, unit, ref, notes,
                   year = years, age = NA_integer_, group = "", fleet = "",
                   lo = NA_real_, hi = NA_real_, source = "official_table", scenario = "") {
  data.frame(assessment_id, type, measure, fleet, survey = "", sex = "",
    region = "", season = "", year, age, age_group = group, value, se = NA_real_,
    lwr = lo, upr = hi, unit, source_type = source, source_reference = ref, notes, scenario)
}
# F and M central curves reproduce the tables within rounding. Figure 29
# total abundance differs from Table 16, so do not attach its interval.
rate <- function(measure, value, limits, ref, fleet = "", group = "") {
  output("mortality", measure, value, "yr-1", ref,
    paste("Digitized fields: lwr, upr. Posterior mean from table, 95% credible limits",
          "from M4 panel to 0.01 per year. Full F differs by fleet. M is common to ages 1-6+."),
    fleet = fleet, group = group, lo = limits[, 1], hi = limits[, 3])
}
selection <- function(curve, fleet, period, ref) {
  output("mortality", "fleet_selectivity_at_age", curve[, 2], "relative selectivity", ref,
    "M4 posterior mean and 95% credible interval, read to 0.01. Age 6 is the plus group.",
    year = NA_integer_, age = ages, fleet = fleet, lo = curve[, 1], hi = curve[, 3],
    source = "digitized", scenario = period)
}
outputs <- rbind(
  output("population", "numbers_at_age", as.vector(t(N[, 1:6])), "million fish",
    "ASMFC 2019 Table 16", "M4 estimates. Age 6 is 6+. Printed zeros retained at 0.01 million precision.",
    year = rep(years, each = 6), age = ages),
  output("population", "total_numbers", N[, 7], "million fish", "ASMFC 2019 Table 16",
    "Reported total, ages 1-6+. The printed estimates differ slightly from Figure 29."),
  output("recruitment", "recruitment", N[, 1], "million fish", "ASMFC 2019 Table 16 and section 4.4",
    "Age-1 abundance in the recruitment year.", age = 1L),
  output("biomass", "SSB", SSB[, 1], "metric tons", "ASMFC 2019 Table 17",
    "Reported spawning stock biomass. Sex convention and within-year timing unresolved."),
  rate("apical_F", F_full[, 1], F_c, "ASMFC 2019 Table 14 and p. 62 Figure 26, commercial M4", commercial),
  rate("apical_F", F_full[, 2], F_r, "ASMFC 2019 Table 14 and p. 62 Figure 26, recreational M4", recreational),
  output("mortality", "apical_F", F_full[, 3], "yr-1", "ASMFC 2019 Table 14",
    "Published maximum of total F across ages, distinct from fleet full F. Do not sum fleet maxima."),
  rate("natural_mortality_at_age", rates[, 1], M, "ASMFC 2019 Table 15 and p. 64 Figure 28, M4",
       group = "1-6+"),
  output("mortality", "total_mortality_summary", rates[, 2], "yr-1", "ASMFC 2019 Table 15",
    "Reported Z corresponds to M plus maximum total F across ages, to rounding."),
  selection(sel_c, commercial, "1982-2017", "ASMFC 2019 p. 60 Figure 24, commercial M4"),
  selection(sel_r1, recreational, "1982-1995", "ASMFC 2019 p. 61 Figure 25, recreational upper M4"),
  selection(sel_r2, recreational, "1996-2017", "ASMFC 2019 p. 61 Figure 25, recreational lower M4"),
  output("management", c("SSB_threshold", "Z_threshold", "Z_target", "F20_percent", "F30_percent"),
    c(6170, 1.43, 1.03, 0.97, 0.57), c("metric tons", rep("yr-1", 4)),
    "ASMFC 2019 section 5.1 and Tables 18-19",
    c("30% of projected unfished SSB at average M. No SSB target.", "Z20% SPR.", "Z30% SPR.",
      "F20% SPR threshold, conditional on Z at or below target.",
      "F30% SPR target, conditional on Z at or below target."),
    year = NA_integer_, scenario = "2019 reference points")
)
stopifnot(all(outputs$lwr <= outputs$value & outputs$value <= outputs$upr, na.rm = TRUE))

assumption <- function(component, setting, value, ref, fleet = "", survey = "", notes = "") {
  data.frame(assessment_id, component, fleet, survey, sex = "", region = "",
             season = "", setting, value, source_reference = ref, notes)
}
model <- "ASMFC 2019 sections 3-4 and 2016 benchmark section 7.1, equation 4"
assumptions <- rbind(
  assumption("population", "structure", "One coastwide stock, sexes combined, annual 1982-2017, ages 1-6+.",
             "ASMFC 2019 sections 1, 3 and 4.2, Table 16"),
  assumption("population", "plus_group", "6", "ASMFC 2019 section 4.2 and Figures 6, 8, 22"),
  assumption("population", "base_run", "M4 with S1 calibrated MRIP, two fleets. DIC -2760.66.",
             "ASMFC 2019 Tables 11-13"),
  assumption("R", "model", "Annual age-1 recruitment estimated separately. No stock-recruit curve.", model),
  assumption("N", "initialization", "Benchmark prior in 1982 is U(1,100) times catch by age.",
             "ASMFC 2016 Table 7.1.2", notes = "Exact update initialization and treatment of age 1 unverified."),
  assumption("N", "cohort_transition", "Survival exp(-sum of fleet F at age - M), no separate cohort error shown.",
             model, notes = "Accumulation at the plus group is not explicit in equation 4."),
  assumption("M", "model", "Estimated random walk on log annual M shared by ages, upper bound 1 per year.",
             paste(model, "and ASMFC 2025 executive summary"),
             notes = "The 2025 review confirms this bound in the 2019 run. The benchmark prior on the initial hyperparameter was U(0.1,0.4)."),
  assumption("F", "model", "Full F by fleet and year times estimated fleet selectivity by age.",
             model, fleet = c(commercial, recreational)),
  assumption("F", "selectivity", c("One age vector, 1982-2017.", "Separate age vectors for 1982-1995 and 1996-2017."),
             "ASMFC 2019 sections 3, 4.2 and Figures 24-25", fleet = c(commercial, recreational)),
  assumption("catch", "likelihood", "Baranov catch in millions by age with lognormal error.",
             "ASMFC 2016 section 7.1 and Tables 7.1.1-2, ASMFC 2019 Table 11",
             fleet = c(commercial, recreational), notes = "Treatment of age 0 in Figure 5 and sparse old-age observations not verified."),
  assumption("catch", "discard_mortality", c("1", "0.1"), "ASMFC 2019 sections 2.1-2.2",
             fleet = c(commercial, recreational)),
  assumption("index", "likelihood",
             "Lognormal observations of survey-specific abundance with spatial random effects. Benchmark uses equal index weights.",
             paste(model, "and ASMFC 2016 section 7.1.3.3"),
             notes = "Seven independent age-1+ surveys, one fishery-dependent age-1+ series and seven YOY surveys. Composite YOY excluded."),
  assumption("index", "sampling_window",
             c("October-November", "February-December", "Fall", "May-September", "August and October",
               "Fall", "Spring and fall survey, fitted season unresolved", "Annual harvest per trip",
               "Fall", "September-October", "Revised July-August series described, exact months unresolved",
               "May-September", "April-October", "August-October", "September"),
             "ASMFC 2019 section 2.5 and Figures 6-22", survey = c(adults, young),
             notes = "Survey coverage. Model equation 4 has no explicit within-year survey timing adjustment."),
  assumption("q", "model", "Time-invariant catchability by index and age. Local availability varies.",
             model, notes = "Benchmark Table 7.1.1 uses ages 3-6+ for MRFSS. Figure 23 includes MRIP age 1, but exact 2019 likelihood age masks are unavailable."),
  assumption("biology", "weight_at_age", "unknown", "ASMFC 2016 Table 2.3.1",
             notes = "Benchmark annual weights stop in 2014. Use in the revised assessment unverified."),
  assumption("biology", "maturity_at_age", "unknown", "ASMFC 2019 section 1.0",
             notes = "The 90-97% range at age 1 is a literature estimate, not a confirmed model input."),
  assumption("biology", "spawning", "unknown", "ASMFC 2019 section 1.0 and Table 17",
             notes = "Regional spawning seasons do not identify a model fraction of mortality before spawning or the SSB sex convention."),
  assumption("uncertainty", "method", "Bayesian posterior means with 95% credible intervals in Figures 24-30.",
             "ASMFC 2019 Figures 24-30", notes = "Table 16 point convention unresolved. Figure 29 means differ from the tabulated totals.")
)

candidate_path <- "database/candidates.csv"
register <- read.csv(candidate_path, colClasses = "character", na.strings = "", fileEncoding = "UTF-8")
row <- which(register$candidate_id == candidate_id)
stopifnot(length(row) == 1L, register$scientific_name[row] == stocks$scientific_name,
          register$candidate_unit_id[row] == stock_id)
candidates <- register[row, ]
candidates$matched_stock_id <- stock_id
candidates$match_status <- "matched"
candidates$import_status <- "partial"
candidates$survey_age_evidence <- paste("Tables 9-10 and Figure 23. Eight age-1+ series with digitized age 1,",
  "seven YOY series. Composite excluded by section 2.5.15. Older ages unresolved.")
candidates$decision_reason <- paste("Partial 2019 M4/S1 import through 2017. ASMFC rejected the 2025 update for management.",
  "Full catch and survey matrices, weights and maturity schedules remain unverified.")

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

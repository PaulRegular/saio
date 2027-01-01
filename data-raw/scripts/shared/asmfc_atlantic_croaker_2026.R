# Same English benchmark and extraction rules, two independent SS base runs.
# Use the entry point in the relevant stock folder.
import_croaker <- function(stock) {
  stock <- match.arg(stock, c("north", "south"))
  north <- stock == "north"
  stock_id <- paste0("asmfc_atlantic_croaker_", stock)
  assessment_id <- paste0(stock_id, "_2026")
  candidate_id <- paste0("ASMFC:ATLANTIC_CROAKER_", toupper(stock))
  manifest <- read.csv("data-raw/provenance/shared/asmfc_atlantic_croaker_2026/sources.csv")
  path <- file.path("source_cache", manifest$cache_folder, manifest$file)
  bytes <- readBin(path, "raw", n = file.size(path))
  stopifnot(length(bytes) == manifest$bytes,
            digest::digest(bytes, "sha256", serialize = FALSE) == manifest$sha256)
  report <- suppressMessages(pdftools::pdf_text(bytes))
  stopifnot(grepl("November 9, 2026", report[1]), grepl("3.30.24.1", report[142], fixed = TRUE))
  years <- 1990:2024
  stocks <- data.frame(
    stock_id, charbonneau_id = "", authority = "ASMFC",
    authority_stock_id = if (north) "Atlantic croaker northern stock" else "Atlantic croaker southern stock",
    scientific_name = "Micropogonias undulatus", common_name = "Atlantic croaker",
    area = if (north) "New Jersey to Carteret County, North Carolina (Cape Lookout)" else
      "South of Carteret County, North Carolina (Cape Lookout) to Florida",
    region = if (north) "US Mid-Atlantic" else "US South Atlantic", ocean = "Northwest Atlantic",
    notes = paste("ASMFC 2026 assessment unit. Separate SS models on either side of Cape Lookout.",
      "See section 2.1 for the boundary. RAM ATLCROAKMATLC refers to an earlier assessment."))
  assessments <- data.frame(
    assessment_id, stock_id, assessment_year = 2026L, terminal_year = 2024L, estimate_terminal_year = 2024L,
    assessment_type = "benchmark", model_family = "Stock Synthesis", model_version = "3.30.24.1",
    is_current = TRUE, is_applied = TRUE, framework_year = 2026L,
    assessment_url = manifest$url, framework_url = manifest$url,
    data_url = "", model_url = "", repository_url = "",
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste("Sciaenids Management Board, 9 November 2026. Base run 1990-2024.",
      "Status uses 2021-2023. Native SS files and conditional age compositions unavailable.",
      if (north) "Check Table 54 upper limits and Table 55 F definition." else
        "Ages 0-5 in Table 61 conflict with the stated 4+ group.",
      paste0("See data-raw/source_reviews/", stock_id, ".md.")))

  # Printed tables. Keep native units and explicit missing observations.
  lines <- function(page) strsplit(report[page], "\n", fixed = TRUE)[[1]]
  rows <- function(page) grep("^ *(19|20)[0-9]{2}( |$)", lines(page), value = TRUE)
  fields <- function(x) strsplit(trimws(gsub("[,%]", "", x)), " +")
  numeric_row <- function(x) {
    x[x %in% c("-", "NA")] <- NA_character_
    as.numeric(x)
  }
  annual <- function(x, expected = years, n = 3L) {
    z <- do.call(rbind, lapply(fields(x), function(v) numeric_row(v[seq_len(n)])))
    z <- z[z[, 1] %in% expected, , drop = FALSE]
    stopifnot(identical(as.integer(z[, 1]), expected))
    z
  }
  ref <- function(table) paste("ASMFC 2026 Section B Table", table)
  input <- function(type, measure, basis, value, unit, reference, notes,
                    year = years, age = NA_integer_, fleet = "", survey = "",
                    region = "", id = "", time = NA_real_, partition = NA_integer_,
                    source = "official_table", transformation = "none") {
    data.frame(assessment_id, type, measure, basis, fleet, survey, sex = "",
      region, season = "", year, year_basis = ifelse(is.na(year), "", "calendar_year"),
      age, value, unit, sampling_time = time, source_type = source,
      source_reference = reference, transformation, notes, observation_id = id,
      length_bin = NA_real_, length_bin_lower = NA_real_, length_bin_upper = NA_real_,
      sample_size = NA_real_, age_error = NA_integer_, partition, weight_bin = NA_real_)
  }
  commercial <- if (north) "Commercial" else c("Commercial_NC_GA", "Commercial_FL")
  recreational <- if (north) "Recreational" else c("Recreational_NC_GA", "Recreational_FL")
  land <- annual(sub("^ *[0-9]+ +[0-9,]+ +", "", rows(192)[2:36]), n = 6)
  scrap <- annual(rows(193), 1994:2024, 4)
  harvest <- annual(rows(203), n = 11)
  pse <- annual(rows(204), n = 7)
  stopifnot(max(abs(land[, 3] + land[, 4] - land[, 5])) <= 1,
            max(abs(rowSums(harvest[, 2:4]) - harvest[, 6])) < 0.021)
  catches <- lapply(seq_along(commercial), function(i) {
    j <- if (north) 2L else i + 2L
    rec <- function(part) {
      retained <- part == 1
      rbind(
        input("catch", if (retained) "landings_numbers" else "discard_numbers",
          "numbers", harvest[, if (retained) j else j + 5], "million fish", ref(29),
          if (retained) "MRIP harvest." else "All releases before applying 15% discard mortality.",
          fleet = recreational[i], partition = part),
        input("catch", "catch_cv", "relative_scale", pse[, if (retained) j else j + 3] / 100,
          "ratio", ref(30), "MRIP proportional SE before SS scaling. Partition 1 harvest, 2 releases.",
          fleet = recreational[i], partition = part, transformation = "Percent divided by 100."))
    }
    rbind(input("catch", "landings_biomass", "biomass", land[, j], "lb", ref(17),
      "Market landings before scrap additions and discards.", fleet = commercial[i]), rec(1L), rec(2L))
  })
  scrap_inputs <- lapply(if (north) 2:3 else 4L, function(j)
    input("catch", "landings_biomass", "biomass", scrap[, j], "metric tons", ref(18),
      "Additional unsorted bait landings, separate from Table 17.", year = scrap[, 1],
      fleet = commercial[1], region = c("Virginia", "Northern_NC", "Southern_NC")[j - 1]))
  shrimp <- fields(rows(if (north) 201 else 202))
  stopifnot(identical(as.integer(vapply(shrimp, '[', "", 1)), years))
  discard <- vapply(seq_along(shrimp), function(i)
    as.numeric(shrimp[[i]][if (years[i] < 2008) 4 else 3]), numeric(1))
  inputs <- rbind(do.call(rbind, catches), do.call(rbind, scrap_inputs),
    input("catch", "discard_numbers", "numbers", discard, "million fish", ref(if (north) 27 else 28),
      ifelse(years < 2008, "Hindcast discards before 95% mortality.",
        "Observer-only discard estimate before 95% mortality."), fleet = "Bycatch"),
    input("M", "natural_mortality_at_age", "per_year", if (north) 0.594 else 0.809, "yr-1",
      ref(44), "Fixed reference M at age 2. SS derives other ages from fitted growth.",
      year = NA_integer_, age = 2L))
  if (north) {
    # Empty cells and printed zeros mean different things in Table 23.
    gear <- rows(197)[-1]
    stopifnot(identical(as.integer(substr(gear, 1, 4)), 1990:2023))
    for (j in 1:2) {
      col <- if (j == 1) substr(gear, 25, 35) else substr(gear, 79, 88)
      value <- as.numeric(gsub(",", "", trimws(col)))
      inputs <- rbind(inputs, input("catch", "discard_biomass", "biomass", value,
        "lb", ref(23), "Mid-Atlantic NEFOP discard component. Blank cells mean no data.",
        year = 1990:2023, fleet = commercial, region = "Mid-Atlantic",
        id = c("gill_net", "trawl")[j], partition = 2L))
    }
  }

  # Survey timing follows Tables 46 and 48. Northern months are approximate.
  index <- function(z, survey, month, table, young = FALSE, error = "unspecified",
                    unit = "number index", note = "") {
    reference <- paste(ref(table), "and Table", if (north) 46 else 48)
    time <- (month - if (north) 0.5 else 1) / 12
    if (error == "unspecified") note <- ifelse(is.na(z[, 3]), note,
      paste(note, "Reported SE", z[, 3], "(scale unspecified)."))
    obs <- input("index", if (young) "recruitment_index" else "relative_abundance_index",
      "index_scale", z[, 2], unit, reference,
      trimws(paste(if (young) "Age 0." else "Age aggregate.",
        if (north) "Timing approximated by midmonth." else "First of month.", note)),
      z[, 1], survey = survey, time = time)
    if (error == "unspecified") return(obs)
    precision <- input("index", error,
      switch(error, log_index_sd = "log_scale", index_sd = "index_scale", "relative_scale"),
      z[, 3], switch(error, log_index_sd = "log index", index_sd = unit, "ratio"),
      reference, "Survey standardization uncertainty before SS weighting.",
      z[, 1], survey = survey, time = time)
    rbind(obs, precision)
  }
  if (north) {
    trawl <- rows(207)
    nefsc <- annual(c(substr(trawl[19:25], 1, 71), substring(trawl, 72)))
    stopifnot(identical(as.integer(nefsc[is.na(nefsc[, 2]), 1]), c(2017L, 2020L)))
    # Figure 130, PDF p. 323 at 360 dpi, rows 525:1430 and columns 520:2230.
    # Zero-based centres of the open circles in that crop, not the blue model fit.
    # The 0 and -6 ticks lie at y = 236.5 and 685.5. See Figure 101 for the raw trend.
    vims_y <- c(337, 222, 225, 177, 395, 286, 698, 202, 248, 300, 437, 495, 274,
      603, 311, 348, 250, 285, 175, 204, 280, 401, 114, 211, 294, 298, 262, 255,
      427, 226, 308, 251, 238, 149, 123)
    vims <- signif(exp((236.5 - vims_y) * 6 / 449), 3)
    inputs <- rbind(inputs,
      index(nefsc, "NEFSC", 11, 33, error = "abundance_index_cv", note = "No survey in 2017 or 2020."),
      index(annual(rows(208)[1:18], 2007:2024), "NEAMAP", 11, 34, error = "log_index_sd"),
      index(annual(rows(208)[-seq_len(18)], 2002:2024), "ChesMMAP", 7, 35, error = "log_index_sd"),
      index(annual(rows(209)), "NC_P195_YOY", 6, 36, TRUE, "recruitment_index_cv", "number per tow"),
      input("index", "recruitment_index", "index_scale", vims, "relative index (SS scale)",
        "ASMFC 2026 Section B p. 270 Figure 130, VIMS_YOY observed circles and Table 46",
        "Age 0. Mid-May approximation. Reading uncertainty about 0.03 log units. Different scale from Figure 101.",
        time = 4.5 / 12, survey = "VIMS_YOY", source = "digitized",
        transformation = "Open-circle centres calibrated to log-index axis, then exponentiated."))
  } else {
    inputs <- rbind(inputs,
      index(annual(rows(210)), "SEAMAP_fall", 10, 37, note = "No survey in 2020."),
      index(annual(rows(211), 1990:2022), "SEAMAP_summer", 7, 38,
        note = "No survey in 2020. Ends 2022 per section 5.1.6.4 and Figure 166."),
      index(annual(rows(212)[1:13], setdiff(2011:2024, 2020L)), "SC_YOY", 4, 39, TRUE, "index_sd",
        note = "Years per Table 39 and Figure 167. Table 48 timing conflicts with sampling months."),
      index(annual(rows(212)[-(1:13)], 2003:2024), "GA_YOY", 7, 40, TRUE))
  }

  # Beginning-of-year population, female spawning biomass, status and uncertainty.
  output <- function(type, measure, value, unit, reference, notes,
                     year = years, age = NA_integer_, group = "", sex = "",
                     lwr = NA_real_, upr = NA_real_, se = NA_real_,
                     fleet = "", survey = "", scenario = "") {
    data.frame(assessment_id, type, measure, fleet, survey, sex, region = "", season = "",
      year, age, age_group = group, value, se, lwr, upr, unit,
      source_type = "official_table", source_reference = reference, notes, scenario)
  }
  ages <- if (north) 0:10 else 0:5
  first <- if (north) 53L else 61L
  npage <- if (north) 222L else 230L
  N <- annual(rows(npage), n = if (north) 13 else 7)
  ssb <- annual(rows(npage + 1L), n = 7)
  status <- annual(rows(npage + 2L), n = if (north) 7 else 8)
  level <- function(page, label) {
    x <- grep(paste0("^ *", label, " "), lines(page), value = TRUE)
    stopifnot(length(x) == 1L)
    numeric_row(fields(x)[[1]][2:4])
  }
  baseline <- rbind(level(npage + 1L, "Unfished"), level(npage + 1L, "Threshold"))
  f_ref <- level(npage + 2L, "Threshold")
  years3 <- 1992:2024
  outputs <- rbind(
    output("population", "numbers_at_age", as.vector(t(N[, ages + 2L])), "thousand fish",
      ref(first), if (north) "Start of fishing year. Age 10 is a plus group." else
        "Start of fishing year. Ages 0-5 as printed. The stated 4+ group conflicts with this table.",
      year = rep(years, each = length(ages)), age = ages),
    output("recruitment", "recruitment", N[, 2], "thousand fish", ref(first),
      "Age 0 at the start of the fishing year.", age = 0L),
    output("biomass", "SSB", ssb[, 3], "metric tons", ref(first + 1L),
      if (north) "Printed 95% CI. Suspect upper limits only 1-2 t above each estimate. Do not use for inference." else
        "Printed asymptotic 95% CI.", sex = "female", lwr = ssb[, 2], upr = ssb[, 4]),
    output("management", "SSB_ratio_to_threshold", ssb[-(1:2), 6], "ratio", ref(first + 1L),
      "Trailing three-year average relative to SSB at 25% SPR. Asymptotic 95% CI.",
      year = years3, sex = "female", lwr = ssb[-(1:2), 5], upr = ssb[-(1:2), 7]),
    output("management", c("unfished_spawning_biomass", "threshold_spawning_biomass"),
      baseline[, 2], "metric tons", ref(first + 1L), "Asymptotic 95% CI.",
      year = NA_integer_, sex = "female", lwr = baseline[, 1], upr = baseline[, 3],
      scenario = c("Unfished", "25% SPR")),
    output("mortality", if (north) "fishing_mortality_summary" else "Fbar",
      status[, 3], "yr-1", paste(ref(first + 2L), "and Figure", if (north) 154 else 189),
      if (north) paste("Annual summary F per Figure 154, with printed 95% CI.",
        "Table 55 header says three-year relative F and ages 1-9. Do not infer its age range or use as a ratio.") else
        "Southern series identified by section 6.2.2.1 and Figure 189 despite northern caption. Asymptotic 95% CI.",
      group = if (north) "" else "1-3", lwr = status[, 2], upr = status[, 4]),
    output("management", "threshold_fishing_mortality", f_ref[2], "yr-1", ref(first + 2L),
      "Threshold row under the age range shown in the table. Asymptotic 95% CI.",
      year = NA_integer_, group = if (north) "1-9" else "1-3", lwr = f_ref[1], upr = f_ref[3],
      scenario = "25% SPR"),
    output("management", "spawning_potential_ratio", status[, 6], "ratio", ref(first + 2L),
      "Annual SPR with asymptotic 95% CI. Printed bounds can extend outside [0, 1].",
      lwr = status[, 5], upr = status[, 7]))
  if (north) {
    outputs <- rbind(outputs, output("population", "total_numbers", N[, 13], "thousand fish",
      ref(53), "Printed total, start of fishing year."))
  } else {
    outputs <- rbind(outputs, output("management", "mean_spawning_potential_ratio",
      status[-(1:2), 8], "ratio", ref(63), "Trailing three-year mean.", year = years3))
  }

  # Fitted parameters retain the model scale. The last two columns are
  # optimization bounds, not confidence intervals.
  pars <- function(page) {
    x <- grep(" +(Fixed|Estimated|Deviation) +", lines(page), value = TRUE)
    z <- strsplit(trimws(x), " +")
    stopifnot(all(lengths(z) == 6L))
    z <- do.call(rbind, z)
    data.frame(key = z[, 1], state = z[, 2], value = as.numeric(z[, 3]), se = numeric_row(z[, 4]))
  }
  life <- pars(if (north) 218 else 225)
  sel <- if (north) rbind(pars(219), pars(220)) else pars(228)
  life_ref <- ref(if (north) 49 else 56)
  key <- function(k) {
    row <- which(life$key == k)
    stopifnot(length(row) == 1L)
    life$value[row]
  }
  stopifnot(key("NatM_Lorenzen_Fem_GP_1") == inputs$value[inputs$type == "M"])
  dev <- life[grepl("RecrDev_", life$key), ]
  stopifnot(identical(as.integer(sub(".*_", "", dev$key)), years))
  growth <- life[grepl("^(L_at|VonBert|CV_|SR_LN|.*_InitAge)", life$key), ]
  outputs <- rbind(outputs,
    output("parameter", growth$key, growth$value,
      ifelse(startsWith(growth$key, "L_at"), "cm",
        ifelse(startsWith(growth$key, "VonBert"), "yr-1",
          ifelse(startsWith(growth$key, "CV_"), "ratio", "log scale"))),
      life_ref, "Fitted SS parameters, including log unfished recruitment in thousands of fish.",
      year = NA_integer_, se = growth$se),
    output("parameter", "recruitment_deviation", dev$value, "log scale", life_ref,
      dev$key, se = dev$se))
  if (north) {
    f <- sel[startsWith(sel$key, "F_fleet_"), ]
    fleet <- "Bycatch"
  } else {
    # Table 57 is split across three pairs of value and SE columns.
    x <- grep("F_.*_YR_", unlist(lapply(226:227, lines)), value = TRUE)
    x <- gsub("\ufb02", "fl", x, fixed = TRUE)
    z <- matrix(unlist(fields(x)), ncol = 3L, byrow = TRUE)
    f <- data.frame(key = z[, 1], value = as.numeric(z[, 2]), se = as.numeric(z[, 3]))
    fleet <- c("2" = recreational[1], "4" = "Bycatch", "6" = recreational[2])[substr(f$key, 9, 9)]
  }
  fyear <- as.integer(sub(".*_YR_([0-9]{4})_s_1", "\\1", f$key))
  stopifnot(all(is.finite(f$value)), !anyNA(fleet), all(table(fyear) == if (north) 1L else 3L),
            identical(sort(unique(fyear)), years))
  outputs <- rbind(outputs, output("mortality", "fishing_mortality_intensity",
    f$value, "yr-1", if (north) ref(50) else ifelse(fleet == recreational[2], ref(58), ref(57)),
    paste("Fleet F before selectivity.", f$key), fyear, fleet = unname(fleet), se = f$se))
  # Match parameter names to the actual fleet and survey numbers.
  labels <- if (north)
    c(commercial, recreational, "VIMS_YOY", "NC_P195_YOY", "ChesMMAP", "Bycatch", "NEFSC", "NEAMAP") else
    c("SEAMAP_fall", recreational[1], commercial[1], "Bycatch", "SEAMAP_summer",
      recreational[2], commercial[2], "GA_YOY", "SC_YOY")
  fixed_q <- sel[sel$state == "Fixed" & startsWith(sel$key, "LnQ_base_"), ]
  sel <- sel[!startsWith(sel$key, "F_fleet_") & sel$state != "Fixed", ]
  nm <- sub(".*(flt_|\\()([1-9]).*", "\\2", sel$key)
  label <- labels[as.integer(nm)]
  stopifnot(!anyNA(label))
  is_survey <- label %in% inputs$survey
  rand <- grepl("_DEVrwalk_", sel$key)
  yr <- rep(NA_integer_, nrow(sel))
  if (north) yr[rand] <- years
  units <- ifelse(startsWith(sel$key, "InitF"), "yr-1",
    ifelse(startsWith(sel$key, "LnQ"), "log scale", "SS parameter scale"))
  outputs <- rbind(outputs, output("parameter", sel$key, sel$value, units,
    if (north) ifelse(is_survey, ref(51), ref(50)) else ref(59),
    paste("Reported SS parameter classification:", sel$state, "Bounds omitted."),
    year = yr, se = sel$se, fleet = ifelse(is_survey, "", label), survey = ifelse(is_survey, label, "")))

  assumption <- function(component, setting, value, reference = "ASMFC 2026 Section B section 6.1",
                         fleet = "", survey = "", notes = "") {
    data.frame(assessment_id, component, fleet, survey, sex = "", region = "", season = "",
               setting, value, source_reference = reference, notes)
  }
  surveys <- if (north) c("VIMS_YOY", "NC_P195_YOY", "ChesMMAP", "NEFSC", "NEAMAP") else
    c("GA_YOY", "SC_YOY", "SEAMAP_summer", "SEAMAP_fall")
  timing <- if (north) c("May", "June", "July", "November", "November") else
    c("July 1", "April 1", "July 1", "October 1")
  fleets <- c(commercial, recreational, "Bycatch")
  config <- if (north) "ASMFC 2026 Section B section 6.1.3 and Tables 45-46, 50-51" else
    "ASMFC 2026 Section B section 6.1.4 and Tables 47-48, 59"
  assumptions <- rbind(
    assumption("population", "structure",
      paste("Annual 1990-2024, sexes combined 1:1. Two-cm centreline bins",
        if (north) "6-46+ cm." else "8-34+ cm.")),
    assumption("population", "plus_group", if (north) "10" else "unknown",
      paste(ref(44), "and", ref(first)),
      notes = if (north) "Age 10+." else "Table 44 and section 6.1 say 4+, Table 61 prints ages 0-5 and Table 56 estimates Early_InitAge_5."),
    assumption("N", "initialization",
      if (north) "Initial F by fleet and Main_InitAge_1 estimated." else "Initial F by fleet and early age deviations 1-5 estimated.", config),
    assumption("recruitment", "model", paste("Age 0. Beverton-Holt steepness fixed at 0.99. Estimated log R0 and annual log deviations.",
      "Fixed sigmaR", key("SR_sigmaR"), "and zero autocorrelation. Bias adjustment tuned."), life_ref),
    assumption("M", "model", "Lorenzen. Fixed at age 2, derived from estimated growth elsewhere.", ref(44)),
    assumption("biology", "growth", if (north) "Von Bertalanffy estimated separately in 1990-2011 and 2012-2024." else
      "Time-invariant estimated von Bertalanffy.", config),
    assumption("biology", "weight", paste("Fixed kg at centreline length L (cm):",
      key("Wtlen_1_Fem_GP_1"), "* L ^", key("Wtlen_2_Fem_GP_1")), paste(life_ref, "and Table 6")),
    assumption("biology", "maturity", paste("Fixed female logistic ogive by length. L50",
      key("Mat50%_Fem_GP_1"), "cm, SS slope", key("Mat_slope_Fem_GP_1")), life_ref),
    assumption("biology", "spawning", "January 1. Reproductive output proportional to mature female mass."),
    assumption("F", "model", "Method 4. Fleet-specific estimated F or hybrid Pope and Baranov solution."),
    assumption("F", "selectivity", if (north) c("Logistic length", "Logistic length", "Fixed age 0 only") else
      c("Double normal length, descending limb fixed 1990-2003 and estimated from 2004.",
        "Mirrors recreational Florida", "Logistic length", "Logistic length", "Fixed age 0 only"),
      config, fleet = fleets),
    assumption("catch", "likelihood", c(rep("Lognormal total including scrap. SE 0.01.", length(commercial)),
      rep("Lognormal harvest plus 15% of releases. Scaled annual MRIP PSE.", length(recreational)),
      "Lognormal bycatch, 95% discard mortality. SE 0.35 through 2007 and 0.30 from 2008."),
      fleet = fleets),
    assumption("catch", "composition", if (north)
      "Multinomial retained length compositions and conditional ages within length. No bycatch composition." else
      "Retained length compositions except Florida commercial and bycatch. No direct age composition."),
    assumption("index", "timing", timing, config, survey = surveys),
    assumption("index", "selectivity", ifelse(endsWith(surveys, "_YOY"), "SS type 33, age 0 only.",
      if (north) "Increasing logistic length." else "Dome-shaped double normal length."), config, survey = surveys),
    assumption("index", "likelihood",
      "Lognormal. Survey uncertainty may be reweighted. Aggregate surveys also supply length and conditional age compositions.",
      survey = surveys),
    assumption("index", "composition_weight",
      "Multinomial, nominal N from trips for lengths and square root of ages sampled for conditional age."),
    assumption("q", "model", ifelse(surveys == "NEFSC", "Estimated log q random walk, deviation SE 0.5.",
      if (north) "Constant, table labels base log q fixed." else
        "Constant, profiled by closed-form ML. Table labels base log q fixed."), config, survey = surveys),
    assumption("q", fixed_q$key, fixed_q$value, ref(if (north) 51 else 59),
      survey = labels[as.integer(sub(".*\\(([1-9])\\).*", "\\1", fixed_q$key))],
      notes = "Table classifies as fixed. Section 6.1.4 describes profiled southern log q."),
    assumption("management", "status",
      "2021-2023 averages relative to 25% SPR reference points. Excludes uncertain 2024 from status.",
      "ASMFC 2026 Section B sections 6.1.2 and 8"))

  records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                  inputs = inputs, outputs = outputs)
  for (name in names(records)) {
    header <- names(read.csv(text = readLines(file.path("database", paste0(name, ".csv")), n = 1L)))
    stopifnot(identical(names(records[[name]]), header))
  }
  path <- "database/candidates.csv"
  register <- read.csv(path, colClasses = "character", na.strings = "", fileEncoding = "UTF-8")
  row <- which(register$candidate_id == candidate_id)
  stopifnot(length(row) == 1L, register$candidate_unit_id[row] == stock_id,
            register$scientific_name[row] == stocks$scientific_name)
  candidate <- register[row, ]
  candidate$matched_stock_id <- stock_id
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"
  candidate$decision_reason <- paste("Partial import of the 2026", stock, "SS base model.",
    "Aggregate removals, indices, biological settings, abundance and status estimates.",
    "Conditional age compositions and complete SS inputs remain unresolved.")
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
    source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
    stopifnot(register$match_status[row] == "new", register$import_status[row] == "not_started",
              !stock_id %in% read.csv("database/stocks.csv")$stock_id,
              !assessment_id %in% read.csv("database/assessments.csv")$assessment_id)
    for (name in names(records)) {
      write.table(records[[name]], file.path("database", paste0(name, ".csv")),
                  sep = ",", append = TRUE, row.names = FALSE, col.names = FALSE,
                  qmethod = "double", na = "", eol = "\n")
    }
    replace_candidate_register_row(path, row, candidate, candidate_id)
  }
  message(assessment_id, " prepared ", nrow(inputs), " inputs, ", nrow(outputs),
          " outputs and ", nrow(assumptions), " assumptions.")
  invisible(c(records, list(candidates = candidate)))
}

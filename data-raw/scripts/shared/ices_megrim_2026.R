# ICES 2026 WGBIE assessment coverage. Both units already have screened SID records.
megrim_candidate <- function(row, north) {
  code <- if (north) "meg.27.7b-k8abd" else "meg.27.8c9a"
  key <- if (north) 26024 else 22577
  stock_id <- if (north) "ices_megrim_north_7b_k8abd" else "ices_meg_27_8c9a"
  stopifnot(nrow(row) == 1L, row$candidate_id == paste0("ICES:", code),
            row$official_stock_id == code, row$candidate_unit_id == stock_id,
            row$scientific_name == "Lepidorhombus whiffiagonis",
            row$organization == "ICES", row$screening_status == "screened",
            is.na(row$matched_stock_id) || row$matched_stock_id == stock_id)
  row$review_date <- "2026-12-31"
  row$detailed_source_url <- paste(
    "https://doi.org/10.17895/ices.pub.32790321.v2",
    paste0("https://asd.ices.dk/viewAdvice/", if (north) 7267 else 7175),
    paste0("https://sag.ices.dk/SAG_API/StockXmlDownload/", key),
    if (north) "https://github.com/ices-advice/2026_meg.27.7b-k8abd/tree/d8cb2985dbeb7999aff4d04c13d27b62b580481c"
    else "https://doi.org/10.17895/ices.pub.23261081.v1", sep = "; ")
  row$catch_age_evidence <- if (north)
    "WGBIE v2 Fig 5.2.1 catch numbers by age 1-7+ in millions, 1990-2025. No public input workbook." else
    "WGBIE v2 Fig 6.3.5 catches by age 1-7+ in millions, 1986-2025. Table 6.3.2b Spanish discards in thousands. Some ages conflict."
  row$survey_age_evidence <- if (north)
    "Tables 5.2.7a-b list FR_IE_IBTS ages 1-10 (2003-25, 2017 missing), Porcupine ages 1-8 (2001-25). Model groups 7+ and masks selected years." else
    "Table 6.3.4 gives G2784 age 1 and total indices. No complete age 2-6 index matrix recovered."
  row$weights_evidence <- if (north)
    "2026 ICES scripts read local catch-weight and survey mean-weight inputs. Values unavailable." else
    "Figure 6.3.6 shows catch mass by age in kt. No verified individual kg-at-age matrix."
  row$maturity_evidence <- if (north)
    "Fixed ogive from a missing workbook. WGBIE 2026 and TAF do not supply its values." else
    "WGBIE 6.3.2.2 refers to the stock annex. B.2.4 gives female maturity ages 0-5+."
  row$mortality_evidence <- "M fixed at 0.2 at all ages per 2026 advice."
  row$timing_evidence <- if (north)
    "2026 bootstrap/indices.R specifies Porcupine 0.50-0.75 and combined FR_IE_IBTS 0.75-1.00." else
    "G2784 identified as Q4. No verified model time fraction."
  row$output_evidence <- paste("SAG", key, "2026 annual recruitment, SSB, total biomass, Fbar. WGBIE v2 fitted catches.")
  row$eligibility <- "unresolved"
  row$decision_reason <- paste("2026 a4a assessment includes catch and survey ages.",
                               "Some plotted bars are unresolved and no independent annual weight vector was recovered.")
  row$notes <- if (north)
    "2026 advice published after the original screening. Distinct from southern megrim." else
    "Southern megrim, distinct from L. boscii in the same area despite the combined TAC."
  row
}

# Read the top outline of each stacked bar, including both landed and discarded fish.
# Coordinates are zero-based in the original RGB image streams of the pinned PDFs.
megrim_bars <- function(bytes, panel) {
  north <- panel == "north"
  biomass <- panel == "south_mass"
  spec <- switch(panel,
    north = c(242167, 493485, 1817, 1186, 136.5, 197.50, 29.84),
    south = c(730281, 239120, 1758, 879, 119.5, 194.31, 20.82),
    south_mass = c(970962, 284168, 1758, 879, 138.5, 189.55, 29.31))
  rgb <- memDecompress(bytes[spec[1] + seq_len(spec[2])], "gzip")
  stopifnot(length(rgb) == 3 * spec[3] * spec[4])
  channel <- matrix(as.integer(rgb[seq(1L, length(rgb), 3L)]), nrow = spec[3])
  y0 <- if (north) c(221, 434.5, 648, 861.5, 1075.5) else c(201, 337.5, 474.5, 610, 746.5)
  unit <- if (biomass) 100 else if (north) 10 else 1
  px <- unit / spec[7]
  years <- if (north) 1990:2025 else 1986:2025
  out <- t(vapply(seq_along(years) - 1, function(i) {
    origin <- y0[i %/% 8 + 1]
    y <- (floor(origin) - if (north) 166 else 95):ceiling(origin + 1)
    centers <- round(spec[5] + (i %% 8) * spec[6] + (0.6 + 0:6) * spec[6] / 7.2)
    vapply(centers, function(x) {
      edges <- y[colSums(channel[x + (-3:3) + 1, y + 1] < 150) >= 5]
      stopifnot(length(edges) > 0L)
      first <- edges[edges <= min(edges) + 1]
      height <- origin - mean(first)
      if (height < 1.5) return(NA_real_)
      round(height * px, if (biomass) 0 else if (north) 1 else 2)
    }, 0)
  }, numeric(7)))
  rownames(out) <- years
  out
}

import_megrim <- function(north) {
  stock_id <- if (north) "ices_megrim_north_7b_k8abd" else "ices_meg_27_8c9a"
  assessment_id <- paste0(stock_id, "_2026")
  candidate_id <- if (north) "ICES:meg.27.7b-k8abd" else "ICES:meg.27.8c9a"
  register_path <- "database/candidates.csv"
  register <- read.csv(register_path, colClasses = "character", na.strings = "", fileEncoding = "UTF-8")
  row <- which(register$candidate_id == candidate_id)
  candidate <- megrim_candidate(register[row, ], north)
  candidate$matched_stock_id <- stock_id
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"
  candidate$decision_reason <- paste("Partial import.", candidate$decision_reason)

  # Verify each local file and cross-check the assessment key against the advice record.
  manifest <- read.csv(file.path("data-raw/provenance", assessment_id, "sources.csv"))
  raw_files <- lapply(seq_len(nrow(manifest)), function(i) {
    path <- file.path("source_cache", stock_id, assessment_id, manifest$file[i])
    bytes <- readBin(path, "raw", file.size(path))
    stopifnot(length(bytes) == manifest$bytes[i],
              digest::digest(bytes, "sha256", serialize = FALSE) == manifest$sha256[i])
    bytes
  })
  names(raw_files) <- tools::file_ext(manifest$file)
  report_bytes <- raw_files[[grep("^wgbie", manifest$file)]]
  report <- suppressMessages(pdftools::pdf_text(report_bytes))
  xml <- xml2::read_xml(raw_files$xml)
  header <- function(name) xml2::xml_text(xml2::xml_find_first(xml, paste0("/Assessment/", name)))
  key <- if (north) 26024 else 22577
  stopifnot(header("StockCode") == candidate$official_stock_id, header("AssessmentYear") == "2026",
            header("Purpose") == "Advice", header("ConfidenceIntervalDefinition") == "90%",
            header("RecruitmentAge") == "1", header("Fage") == if (north) "3-6" else "2-4",
            grepl(paste0('name="adviceRecord.AssessmentKey" value="', key, '"'),
                  rawToChar(raw_files$html), fixed = TRUE))
  years <- if (north) 1984:2025 else 1986:2025
  sag <- paste("ICES SAG", key)
  annual <- xml2::xml_find_all(xml, "//Fish_Data")
  values <- function(name) as.numeric(xml2::xml_text(xml2::xml_find_first(annual, name)))
  series <- function(name) head(values(name), -1L)
  stopifnot(all(values("Year") == c(years, 2026)))

  report_url <- "https://doi.org/10.17895/ices.pub.32790321.v2"
  repo <- if (north) paste0("https://github.com/ices-advice/2026_meg.27.7b-k8abd/tree/",
    "d8cb2985dbeb7999aff4d04c13d27b62b580481c/2026_meg.27.7b-k8abd_assessment") else ""
  stocks <- data.frame(stock_id, charbonneau_id = "", authority = "ICES",
    authority_stock_id = candidate$official_stock_id, scientific_name = candidate$scientific_name,
    common_name = "Megrim",
    area = if (north) "ICES divisions 7.b-k, 8.a-b and 8.d" else "ICES divisions 8.c and 9.a",
    region = if (north) "West and southwest of Ireland, Bay of Biscay" else
      "Cantabrian Sea and Atlantic Iberian waters", ocean = "Northeast Atlantic",
    notes = "Lepidorhombus whiffiagonis only. Four-spot megrim L. boscii is assessed separately.")
  assessments <- data.frame(assessment_id, stock_id, assessment_year = 2026L, terminal_year = 2025L,
    estimate_terminal_year = 2026L, assessment_type = "update", model_family = "a4a",
    model_version = if (north) "October 2026 update" else "FLa4a 1.8.2",
    is_current = TRUE, is_applied = TRUE, framework_year = NA_integer_,
    assessment_url = report_url,
    framework_url = if (north) "" else "https://doi.org/10.17895/ices.pub.23261081.v1",
    data_url = manifest$url[grepl("xml$", manifest$file)], model_url = "", repository_url = repo,
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste(sag, "2027 advice. Catch numbers digitized from stacked bars. Age weights unavailable.",
      if (north) "2025 recruitment assumed." else "2026 recruitment in advice differs from SAG.",
      paste0("See data-raw/source_reviews/", stock_id, ".md.")))

  lines <- function(p) trimws(unlist(strsplit(report[p], "\n", fixed = TRUE)))
  split_row <- function(x) strsplit(gsub("[*]", "", x), "[[:space:]]+")
  rows <- function(p, n) {
    fields <- split_row(grep("^(19|20)[0-9]{2}[*]? ", lines(p), value = TRUE))
    do.call(rbind, lapply(fields, function(x) {
      x[x == "NA"] <- NA_character_
      as.numeric(x[seq_len(n)])
    }))
  }
  ref <- function(table) paste("ICES WGBIE 2026 v2 Table", table)
  input <- function(type, measure, basis, value, unit, reference, notes,
                    year = years, age = NA_integer_, fleet = "", survey = "",
                    sex = "", id = "", sample_size = NA_real_,
                    source = "official_table", transformation = "none") {
    data.frame(assessment_id, type, measure, basis, fleet, survey, sex,
      region = "", season = "", year, year_basis = ifelse(is.na(year), "", "calendar_year"),
      age, value, unit, sampling_time = NA_real_, source_type = source,
      source_reference = reference, transformation, notes, observation_id = id,
      length_bin = NA_real_, length_bin_lower = NA_real_, length_bin_upper = NA_real_,
      sample_size, age_error = NA_integer_, partition = NA_integer_, weight_bin = NA_real_)
  }

  summary <- if (north) rows(15, 5) else head(rows(17, 12), -1L)
  tab <- ref(if (north) "5.2.2" else "6.3.5")
  stopifnot(all(summary[, 1] == years),
    max(abs(summary[, 2] - series("Landings"))) <= 0.5,
    all(summary[, 3] == series("Discards")), all(summary[, 4] == series("Catches")))
  inputs <- rbind(
    input("catch", "landings_biomass", "biomass", series("Landings"), "t", paste(sag, tab),
      "Stock total landings. SAG retains sub-tonne precision where available.", fleet = "Total"),
    input("catch", "discard_biomass", "biomass", series("Discards"), "t", paste(sag, tab),
      "Stock total discards.", fleet = "Total"),
    input("catch", "catch_biomass", "biomass", series("Catches"), "t", paste(sag, tab),
      "Reported total, independent rounding of components.", fleet = "Total"),
    input("M", "natural_mortality_at_age", "per_year", 0.2, "yr-1",
      if (north) "ICES 2026 northern megrim advice and TAF bootstrap/stock.R" else
        "ICES 2026 southern megrim advice and Stock Annex B.2.3",
      "Constant over all ages and years. Terminal age 7+.", NA_integer_, 1:7,
      source = "official_document", transformation = "Expand fixed M over assessment ages."))
  panels <- function(panel) {
    mass <- panel == "south_mass"
    x <- megrim_bars(report_bytes, panel)
    year <- rep(as.integer(rownames(x)), each = 7)
    value <- as.vector(t(x))
    note <- if (mass) "Total mass per age, not individual weight. Resolution about 3.4 tonnes." else
      if (north) "Resolution about 0.34 million. Age 1 excluded from the model through 2000." else
        "Resolution about 0.05 million. Some age cells conflict with Table 6.3.2b, especially 2011."
    if (!north && mass)
      note <- paste(note, "Annual sums may differ from Table 6.3.5, particularly 1986-88.")
    if (!north && !mass) {
      conflict <- paste(year, 1:7) %in% c("1996 3", "2000 2", "2011 2", "2011 3", "2012 2")
      note <- ifelse(conflict, paste(note, "Spanish discards exceed this bar by over 50000 fish."), note)
    }
    input("catch", if (mass) "biomass_at_age" else "numbers_at_age",
      if (mass) "biomass" else "numbers", value, if (mass) "t" else "million fish",
      paste("ICES WGBIE 2026 v2 Figure", if (north) "5.2.1" else if (mass) "6.3.6" else "6.3.5"),
      paste("Stacked catch. Age 7+. Unresolved bars missing.", note),
      year, 1:7, fleet = "Total", source = "digitized",
      transformation = if (mass) "Top of stacked bar on kt axis, multiplied by 1000 to tonnes." else
        "Top of stacked bar on million-fish axis. No normalization.")
  }

if (north) {
    # Retain the full tabulations before the exclusions and plus group in the TAF scripts.
    survey <- function(p, first, last_age, label, unit) {
      z <- rows(p, last_age + 1)
      stopifnot(all(z[, 1] == first:2025))
      y <- rep(z[, 1], each = last_age)
      age <- rep(seq_len(last_age), nrow(z))
      input("index", "numbers_at_age", "numbers", as.vector(t(z[, -1])), unit,
        ref(if (p == 19) "5.2.7a" else "5.2.7b"),
        ifelse(y == 2017 & p == 19, "Source missing in 2017.",
          ifelse(y %in% 2015:2021 & age <= 3, "Tabulated but excluded by 2026 model.",
            "Published ages before 7+ pooling. Timing interval in assumptions.")),
        y, age, survey = label)
    }
    ratio <- rows(17, 2)
    france <- rows(21, 4)
    porcupine <- rows(22, 6)
    stopifnot(all(ratio[, 1] == 2008:2025), all(france[, 1] == 2003:2025),
              all(porcupine[, 1] == 2001:2025), all(porcupine[, 1] == porcupine[, 4]))
    inputs <- rbind(inputs, panels("north"),
      input("catch", "discard_fraction", "proportion_biomass", ratio[, 2] / 100, "proportion",
        ref("5.2.4"), "Rounded discard fraction by weight.", ratio[, 1], fleet = "Total",
        transformation = "Reported percent divided by 100."),
      survey(19, 2003, 10, "G9527_G7212", "fish per 10 hours"),
      survey(20, 2001, 8, "G5768", "fish per 30 min"),
      input("index", "relative_biomass_index", "index_scale", france[, 2], "kg/h", ref("5.2.8"),
        sprintf("Context only. Table header used. 95%% bounds %g to %g.", france[, 3], france[, 4]),
        france[, 1], survey = "G9527_G7212"),
      input("index", "relative_biomass_index", "index_scale", porcupine[, 2], "kg per 30 min",
        ref("5.2.8"), sprintf("Context only. SE %g. Standardized to 30 min.", porcupine[, 3]),
        porcupine[, 1], survey = "G5768"),
      input("index", "relative_abundance_index", "index_scale", porcupine[, 5], "fish per 30 min",
        ref("5.2.8"), sprintf("Context only. SE %g. Standardized to 30 min.", porcupine[, 6]),
        porcupine[, 1], survey = "G5768"))
  } else {
    # Biological schedule named in section 6.3.2.2, retained in the shared WGBIE cache.
    path <- "source_cache/shared/ices_wgbie_2026/megrim_stock_annex_2023.pdf"
    annex <- readBin(path, "raw", file.size(path))
    stopifnot(digest::digest(annex, "sha256", serialize = FALSE) ==
              "f186e75df32910b5f360c905925d79572b4b1b748166241793e9ba58fae44177")
    stopifnot(max(abs(summary[, 6] - series("TBiomass"))) < 0.005,
              max(abs(summary[, 7] - series("StockSize"))) < 0.5,
              max(abs(summary[, 9] - series("Recruitment"))) < 0.005,
              max(abs(summary[, 11] - series("FishingPressure"))) < 0.0005)
    # Three column blocks of discard numbers, distinct from total catch.
    block <- lines(13)
    headers <- grep("^(1986|2001|2016) ", block)
    discards <- do.call(cbind, lapply(headers, function(j) {
      v <- split_row(block[j + 0:7])
      stopifnot(all(sapply(v[-1], "[", 1L) == as.character(1:7)),
                all(lengths(v[-1]) == length(v[[1]]) + 1))
      z <- do.call(rbind, lapply(v[-1], function(a) as.numeric(a[-1])))
      colnames(z) <- v[[1]]
      z
    }))
    stopifnot(identical(as.integer(colnames(discards)), years))
    ratios <- function(label, skip = 1L) {
      v <- split_row(grep(label, block, value = TRUE))
      unlist(lapply(v, function(a) as.numeric(tail(a, -skip))))
    }
    yr <- ratios("^Year ")
    cv <- ratios("^CV")
    stopifnot(length(yr) == 27L, length(cv) == 19L, yr[19] == 2017)
    length_sample <- grep("^Mean weight", lines(15), value = TRUE)
    landed_weight <- unlist(lapply(split_row(length_sample), function(x) as.numeric(tail(x, -3))))
    stopifnot(length(landed_weight) == 36)
    # Table 6.3.4 repeats year at the start of each of its three sections.
    v <- grep("^[A,B*]*(19|20)[0-9]{2} ", lines(16), value = TRUE)
    spanish <- t(vapply(split_row(gsub("[AB,]", "", v)), function(x) {
      j <- which(x == x[1])
      stopifnot(length(j) == 3L)
      if (x[1] == "1987") return(c(1987, rep(NA_real_, 6)))
      as.numeric(c(x[1], x[j[2] - 2:1], x[j[3] - 2:1], tail(x, 2)))
    }, numeric(7)))
    stopifnot(all(spanish[, 1] == 1983:2025))
    spanish_series <- function(measure, col, unit, note, age = NA_integer_) {
      input("index", measure, if (is.na(age)) "index_scale" else "numbers",
        spanish[, col], unit, ref("6.3.4"), ifelse(spanish[, 1] == 1987, "No survey.", note),
        spanish[, 1], age = age, survey = "G2784")
    }
    catches <- panels("south")
    mass <- panels("south_mass")
    conflict <- as.vector(discards) - 1000 * catches$value > 50
    stopifnot(sum(conflict, na.rm = TRUE) == 5L,
      all(which(conflict) == grep("Spanish discards exceed", catches$notes)),
      max(abs(tapply(mass$value, mass$year, sum, na.rm = TRUE) - summary[, 4])) <= 42)
    inputs <- rbind(inputs, catches, mass,
      input("maturity", "maturity_at_age", "proportion", c(0.06, 0.55, 0.96, rep(1, 4)),
        "proportion", "ICES 2026 WGBIE section 6.3.2.2 and stock annex B.2.4",
        "Fixed histological female ogive. Age 0 lies outside the assessment.",
        NA_integer_, 1:7, sex = "female", transformation = "Repeat 5+ maturity at ages 5, 6 and 7+."),
      input("catch", "discard_numbers_at_age", "numbers", as.vector(discards), "thousand fish",
        ref("6.3.2b"), "Spanish trawlers. Includes imputation. Some cells conflict with Figure 6.3.5.",
        rep(years, each = 7), 1:7, fleet = "Spanish trawlers"),
      input("catch", "discard_fraction", "proportion_biomass", ratios("^Weight Ratio", 2),
        "proportion", ref("6.3.2a"), "Onboard sample, weight basis.", yr, fleet = "Spanish trawlers"),
      input("catch", "discard_fraction", "proportion_numbers", ratios("^Number Ratio", 2),
        "proportion", ref("6.3.2a"), "Onboard sample, numbers basis.", yr, fleet = "Spanish trawlers"),
      input("catch", "discard_fraction_cv", "relative_scale", c(cv / 100, rep(NA, 8)), "ratio",
        ref("6.3.2a"), "CV row after weight ratio, blank cells remain missing.",
        yr, fleet = "Spanish trawlers", transformation = "Percent divided by 100."),
      input("catch", "mean_body_weight", "g_per_fish", landed_weight, "g", ref("6.3.3b"),
        "Mean across landed ages.", 1990:2025, fleet = "Landings"),
      spanish_series("relative_biomass_index", 2, "kg per 30 min",
        sprintf("Context only. SE %g.", spanish[, 3])),
      spanish_series("relative_abundance_index", 4, "fish per 30 min",
        sprintf("Context only. SE %g.", spanish[, 5])),
      spanish_series("numbers_at_age", 6, "fish per 30 min", "Age 0 excluded from the fit.", 0L),
      spanish_series("numbers_at_age", 7, "fish per 30 min",
        ifelse(spanish[, 1] < 1988 | spanish[, 1] %in% c(2003, 2013),
          "Outside survey years given in advice.", "Age 1 recruitment index. Other fitted ages unavailable."), 1L))
  }

# Keep the report's fitted catches separate from its observed removals.
  output <- function(type, measure, value, unit, reference, notes,
                     year = years, age = NA_integer_, group = "",
                     lwr = NA_real_, upr = NA_real_, scenario = "") {
    data.frame(assessment_id, type, measure, fleet = "", survey = "", sex = "", region = "",
      season = "", year, age, age_group = group, value, se = NA_real_, lwr, upr, unit,
      source_type = "official_table", source_reference = reference, notes, scenario)
  }
  historical <- function(key, type, measure, unit, age = NA_integer_, group = "") {
    notes <- rep("ICES advice series. Reported 90% bounds where supplied.", length(years))
    if (key == "Recruitment" && north)
      notes[years == 2025] <- "Assumed geometric mean of 2011-2024 recruitment. No interval."
    output(type, measure, series(key), unit, sag, notes, age = age, group = group,
      lwr = series(paste0("Low_", key)), upr = series(paste0("High_", key)))
  }
  fages <- header("Fage")
  forecast_ref <- ref(if (north) "5.2.10a" else "6.3.6")
  forecast <- function(type, measure, value, year, unit = "t", note = "2026 short-term forecast.",
                       age = NA_integer_, group = "") {
    output(type, measure, value, unit, forecast_ref, note, year, age, group,
           scenario = ifelse(year == 2026L, "intermediate_year", "short_term_forecast"))
  }
  outputs <- rbind(
    historical("Recruitment", "recruitment", "recruitment", "thousand fish", 1L),
    historical("StockSize", "biomass", "SSB", "t"),
    historical("TBiomass", "biomass", "total_biomass", "t"),
    historical("FishingPressure", "mortality", "Fbar", "yr-1", group = fages),
    output("catch", "expected_catch_biomass", summary[, 5], "t", tab, "Model fitted catches."),
    output("biomass", "SSB", tail(values("StockSize"), 1), "t", sag,
      "Interim year.", 2026L, scenario = "intermediate_year"),
    forecast("biomass", "SSB", if (north) 44895 else 9549, 2027L),
    forecast("mortality", "Fbar", if (north) 0.176 else 0.067, 2026L,
      "yr-1", "Average Fbar over 2023-2025.", group = fages),
    forecast("recruitment", "recruitment", if (north) 158226 else 4351, 2026:2027, "thousand fish",
      if (north) "Geometric mean over 2011-24." else
        "Geometric mean over 1998-2023. Advice differs from the 2026 SAG value.", 1L),
    forecast("catch", "expected_catch_biomass", if (north) 11362 else 737, 2026L),
    forecast("catch", "expected_landings_biomass", if (north) 9625 else 705, 2026L),
    forecast("catch", "expected_discard_biomass", if (north) 1737 else 32, 2026L),
    output("management", c("Blim", "Bpa", "MSYBtrigger", "Fmsy"),
      as.numeric(vapply(c("Blim", "Bpa", "MSYBtrigger", "FMSY"), header, "")),
      c("t", "t", "t", "yr-1"), sag, "ICES reference points.", year = NA_integer_,
      scenario = "2026 reference points"))
  if (!north) {
    outputs <- rbind(outputs,
      output("recruitment", "recruitment", tail(values("Recruitment"), 1), "thousand fish",
        sag, "SAG only. Disagrees with advice and WGBIE, which use 4351.", 2026L, age = 1L,
        scenario = "SAG_intermediate_year"),
      output("diagnostic", rep(c("SSB_cv", "recruitment_cv", "Fbar_cv"), each = length(years)),
        as.vector(summary[, c(8, 10, 12)]), "ratio", tab, "Printed model coefficient of variation."))
  }

  # Model settings and observation years.
  section <- if (north) "ICES WGBIE 2026 section 5.2" else "ICES WGBIE 2026 section 6.3"
  assumption <- function(component, setting, value, reference = section, survey = "", notes = "") {
    data.frame(assessment_id, component, fleet = "", survey, sex = "", region = "", season = "",
               setting, value, source_reference = reference, notes)
  }
  assumptions <- rbind(
    assumption("population", "structure", "Annual a4a, age 1 to 7+."),
    assumption("catch", "input", "Catch numbers at age include landings and discards."),
    assumption("M", "model", "Fixed M 0.2 per year at all ages.", "ICES 2026 advice, input data"),
    assumption("N", "initial", if (north) "~ s(age, k = 3)" else "~ factor(age)",
      notes = if (north) "Formula and TAF agree. Prose instead says independent estimates." else ""),
    assumption("recruitment", "model", "Year effect. Freely estimated annual recruitment at age 1."),
    assumption("F", "Fbar_ages", fages),
    assumption("F", "model", if (north)
      "Smooth age selectivity k=5 through 1990, 1991-2013 and from 2014. Annual factor." else
      "Age and year factors, same F for ages 6 and 7+."),
    assumption("catch", "variance", "~ s(age, k = 3)"),
    assumption("index", "variance", "Constant by age and year within survey."))
  if (north) {
    taf <- "ICES 2026 TAF bootstrap/indices.R and 1. Model_Fit_.R"
    surveys <- c("G5768", "G9527_G7212")
    assumptions <- rbind(assumptions,
      assumption("biology", "weight", paste("Commercial catch weights, survey stock weights in kg.",
        "Use 2003-05 mean by age before 2003."), "ICES 2026 TAF bootstrap/stock.R"),
      assumption("biology", "maturity", "Static ogive, values absent.", "ICES 2026 advice, input data"),
      assumption("biology", "spawning", "No F or M before spawning.", "ICES 2026 TAF bootstrap/stock.R"),
      assumption("q", "model", "~ s(age, k = 4)", taf, surveys),
      assumption("index", "survey_interval", c("0.50-0.75", "0.75-1.00"), taf, surveys),
      assumption("index", "age_inputs",
        "Pool 7+, zeros treated as missing, exclude ages 1-3 during 2015-2021.", taf, surveys),
      assumption("index", "excluded_year", "2017", taf, surveys[2]),
      assumption("catch", "excluded_ages", "No age 1 in 1984-2000.", taf),
      assumption("uncertainty", "method", "MCMC. Final-year recruitment replaced by 2011-24 geometric mean."))
  } else {
    assumptions <- rbind(assumptions,
      assumption("biology", "weight",
        "Catch weights also used for stock. Figure 6.3.6 plots mass per age, no individual kg schedule."),
      assumption("biology", "maturity", "Constant female histological ogive.",
        "ICES WGBIE 2026 section 6.3.2.2 and stock annex B.2.4"),
      assumption("q", "model", "~ I(1/(1 + exp(-age)))", survey = "G2784"),
      assumption("index", "age_inputs", "Ages 1-6, 1988-2025 except 2003 and 2013.",
        "ICES 2026 southern megrim advice and WGBIE 6.3.2.3", "G2784"),
      assumption("index", "timing", "Q4, exact fraction unavailable.", survey = "G2784"),
      assumption("index", "excluded_indices", "Portuguese October and crustacean surveys excluded."))
  }

  records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                  inputs = inputs, outputs = outputs)
  for (name in names(records)) {
    header <- names(read.csv(text = readLines(file.path("database", paste0(name, ".csv")), n = 1L)))
    stopifnot(identical(names(records[[name]]), header))
  }
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
    source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
    stocks_db <- read.csv("database/stocks.csv")
    stopifnot(register$match_status[row] == "new", register$import_status[row] == "not_started",
              !stock_id %in% stocks_db$stock_id,
              !candidate$official_stock_id %in% stocks_db$authority_stock_id,
              !assessment_id %in% read.csv("database/assessments.csv")$assessment_id)
    for (name in names(records)) {
      write.table(records[[name]], file.path("database", paste0(name, ".csv")),
                  sep = ",", append = TRUE, row.names = FALSE, col.names = FALSE,
                  qmethod = "double", na = "", eol = "\n")
    }
    replace_candidate_register_row(register_path, row, candidate, candidate_id)
  }
  message(assessment_id, " prepared ", nrow(inputs), " inputs, ", nrow(outputs),
          " outputs and ", nrow(assumptions), " assumptions.")
  invisible(c(records, list(candidates = candidate)))
}

# Annual sample counts and weight schedules are specific to the assessment vintage.
herring_reports <- function() {
  folder <- "data-raw/provenance/dfo_pacific_herring_2026"
  sources <- read.csv(file.path(folder, "sources.csv"))
  doc <- function(key) {
    src <- sources[endsWith(sources$file, paste0(key, ".pdf")), ]
    f <- file.path("source_cache/shared/dfo_pacific_herring_2026", src$file)
    stopifnot(nrow(src) == 1, file.size(f) == src$bytes,
      digest::digest(readBin(f, "raw", src$bytes), algo = "sha256", serialize = FALSE) == tolower(src$sha256))
    list(url = src$url, pages = pdftools::pdf_text(f))
  }
  list(sca = doc("41329016"), prd = doc("41320414"), framework = doc("4133758x"),
       old = doc("40944670"), circles = read.csv(file.path(folder, "transcriptions/figure3_pixels.csv")))
}

herring_tables <- function(report, pages) {
  z <- trimws(gsub("[[:space:]]+", " ", unlist(strsplit(report$pages[pages], "\n"))))
  z <- gsub(",", "", z[nzchar(z)])
  function(no, n, years = NULL) {
    header <- paste0("Table ", no, ". ")
    start <- which(startsWith(z, header))
    stopifnot(length(start) == 1)
    end <- min(c(which(startsWith(z, "Table ") & seq_along(z) > start), length(z) + 1))
    rows <- z[(start + 1):(end - 1)]
    mat <- grep("^(19|20)[0-9]{2} ([-0-9.]|NA)", rows, value = TRUE)
    if (!length(mat) || any(lengths(strsplit(mat, " ")) != n + 1))
      stop("Check printed cells in table ", no)
    d <- read.table(text = mat, stringsAsFactors = FALSE)
    if (!is.null(years)) stopifnot(identical(d[[1]], years))
    d
  }
}

pacific_herring <- function(code, reports = herring_reports()) {
  area <- c(HG = "Haida Gwaii", PRD = "Prince Rupert District",
            CC = "Central Coast", WCVI = "West Coast of Vancouver Island")[[code]]
  stock <- paste0("dfo_herring_", tolower(code))
  current <- if (code == "PRD") reports$prd else reports$sca
  method <- if (code == "PRD") reports$framework else reports$old
  record <- function(y) paste(stock, y, sep = "_")
  reference <- paste0("See data-raw/source_reviews/", stock, ".md.")
  stocks <- data.frame(stock_id = stock, charbonneau_id = "", authority = "DFO",
    authority_stock_id = code, scientific_name = "Clupea pallasii",
    common_name = paste(area, "Pacific herring"), area, region = "British Columbia",
    ocean = "Northeast Pacific", notes = "One major DFO Pacific herring assessment region.")
  prd <- code == "PRD"
  assessments <- data.frame(assessment_id = record(c(2025, 2017)), stock_id = stock,
    assessment_year = c(2025, 2017), terminal_year = c(if (prd) 2024 else 2025, 2017),
    estimate_terminal_year = c(if (prd) 2024 else 2025, 2017), assessment_type = c("update", "full"),
    model_family = c(if (prd) "SISCAH" else "SCA", "SCA"),
    model_version = c(if (prd) "PRD operating model" else "2025 SCA", "ISCAM AM1 and AM2"),
    is_current = c(TRUE, FALSE), is_applied = TRUE, framework_year = c(if (prd) 2024 else 2017, 2017),
    assessment_url = c(current$url, reports$old$url), framework_url = c(method$url, reports$old$url),
    data_url = c(current$url, reports$old$url), model_url = "", repository_url = "",
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste(c("Current production run.", "Historical assessment with detailed age tables."), reference))

  assumption <- function(component, setting, value, ref, survey = "") {
    data.frame(assessment_id = id, component, fleet = "", survey, sex = "", region = "",
      season = "", setting, value, source_reference = ref, notes = "")
  }
  obs <- function(type, measure, basis, year, age, value, unit, ref, fleet = "", survey = "",
                  note = "", source = "official_table", conversion = "none") {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex = "", region = "",
      season = "", year, year_basis = ifelse(is.na(year), "", "model_year"), age, value,
      unit, sampling_time = NA_real_, source_type = source, source_reference = ref,
      transformation = conversion, notes = note, observation_id = "", length_bin = NA,
      length_bin_lower = NA, length_bin_upper = NA, sample_size = NA, age_error = NA,
      partition = "", weight_bin = NA)
  }
  result <- function(type, measure, year, value, unit, ref, scenario = "", low = NA_real_,
                     high = NA_real_, note = "", age = NA_integer_, survey = "",
                     source = "official_table") {
    data.frame(assessment_id = id, type, measure, fleet = "", survey, sex = "", region = "",
      season = "", year, age, age_group = "", value, se = NA_real_, lwr = low, upr = high,
      unit, source_type = source, source_reference = ref, notes = note, scenario)
  }
  posterior <- function(x, type, measure, unit, ref, model = "", age = NA, survey = "") {
    stopifnot(all(x[[2]] <= x[[3]]), all(x[[3]] <= x[[4]]))
    rbind(result(type, measure, x[[1]], x[[3]], unit, ref, model, x[[2]], x[[4]],
                 "Posterior median with 5th and 95th percentiles.", age, survey),
          result(type, measure, x[[1]], x[[5]], unit, ref, trimws(paste(model, "MPD")),
                 note = "Maximum posterior density estimate.", age = age, survey = survey))
  }
  series <- function(tab, no, rec, years, label, model = "") {
    b <- tab(no, 8, years)
    r <- tab(rec, 4, years)
    ref <- paste(label, "Table", no)
    rbind(posterior(b, "biomass", "SSB", "thousand tonnes", ref, model),
      posterior(b[c(1, 6:9)], "biomass", "relative_spawning_biomass", "ratio", ref, model),
      posterior(r, "recruitment", "recruitment", "million fish",
                paste(label, "Table", rec), model, 2))
  }

  # Appendix B belongs to the two 2017 base cases only.
  id <- record(2017)
  j <- match(code, c("HG", "PRD", "CC", "SOG", "WCVI"))
  appendix <- herring_tables(reports$old, 209:259)
  table_b <- function(i) paste0("B.", i)
  cite <- function(i) paste("DFO 2018/028 Table", table_b(i))
  land <- appendix(table_b(j), 3, 1951:2017)
  spawn <- appendix(table_b(7 + j), 2, 1951:2017)
  count <- appendix(table_b(14 + j), 10)
  weight <- appendix(table_b(21 + j), 9, 1951:2017)
  fleet <- c("Other fisheries", "Roe seine", "Roe gillnet")
  ages <- function(x) rep(2:10, each = nrow(x))
  stopifnot(!anyDuplicated(count[1:2]), all(count[[2]] %in% 1:3),
            all(spawn[[3]] == ifelse(spawn[[1]] < 1988, "Surface", "Dive")))
  maturity <- function() {
    obs("maturity", "maturity_at_age", "proportion", NA, 2:10, c(.25, .90, rep(1, 7)),
        "proportion", "DFO 2018/028 pp. 14, 19", note = "Fixed schedule. Age 10 is a plus group.",
        source = "official_document")
  }
  inputs <- rbind(
    obs("catch", "landings_biomass", "biomass", land[[1]], NA, unlist(land[-1], use.names = FALSE),
        "thousand tonnes", cite(j), rep(fleet, each = 67)),
    obs("index", "relative_biomass_index", "index_scale", spawn[[1]], NA, spawn[[2]],
        "thousand tonnes", cite(j + 7), survey = paste(spawn[[3]], "spawn survey")),
    obs("catch", "frequency_at_age", "native_frequency", count[[1]], ages(count),
        unlist(count[-(1:2)], use.names = FALSE), "fish", cite(j + 14), fleet[count[[2]]],
        note = "Biological sample counts. Seine includes test samples. Age 10 is a plus group."),
    obs("weight", "weight_at_age", "kg_per_fish", weight[[1]], ages(weight),
        unlist(weight[-1], use.names = FALSE), "kg/fish", cite(j + 21),
        note = "Commercial and test seine. Age 10 is a plus group."), maturity())
  historical <- herring_tables(reports$old, 43:50)
  no <- 18 + (j - 1) * 2
  outputs <- rbind(series(historical, no, no + 10, 2007:2017, "DFO 2018/028", "AM2"),
                   series(historical, no + 1, no + 11, 2007:2017, "DFO 2018/028", "AM1"))
  assumptions <- rbind(assumption("model", "ages", "2 to 10+", cite(j + 14)),
    assumption("survey", "catchability",
               "AM1 estimates surface and dive q. AM2 fixes dive q at 1 and estimates surface q.",
               "DFO 2018/028 Summary"))

  # The current SCA and PRD operating model have different terminal years.
  id <- record(2025)
  tab <- herring_tables(reports$sca, 16:21)
  landed <- tab(2, 5, 2016:2025)
  if (prd) landed <- subset(landed, V1 <= 2024)
  inputs <- rbind(inputs,
    obs("catch", "landings_biomass", "biomass", landed[[1]], NA, landed[[j + 1]], "tonnes",
        "DFO 2026/014 Table 2", "All fisheries",
        note = "Reported landed catch. Excludes spawn on kelp removals."))
  if (prd) {
    stopifnot(grepl("0, 0.25, 0.9, 1", reports$framework$pages[51], fixed = TRUE),
              grepl("45.2 kt", current$pages[13], fixed = TRUE))
    inputs <- rbind(inputs, obs("maturity", "maturity_at_age", "proportion", NA, 1:10,
      c(0, .25, .90, rep(1, 7)), "proportion", "DFO 2024/066 Table 1",
      note = "Nominal SISCAH schedule. Exact production precision unverified."))
    assumptions <- rbind(assumptions,
      assumption("model", "ages", "1 to 10+", "DFO 2024/066 Table 1"),
      assumption("mortality", "M", "Density dependent", "DFO 2026/006 Appendix A"),
      assumption("model", "run", "Single operating model to 2024", "DFO 2026/006 pp. 12-13, 25"))
    outputs <- rbind(outputs,
      result("biomass", "SSB", 2024, 45.2, "thousand tonnes", "DFO 2026/006 p. 13",
             note = "Operating model posterior median.", source = "official_document"),
      result("biomass", "unfished_spawning_biomass", NA, 48.95, "thousand tonnes",
             "DFO 2026/006 p. 13", note = "Operating model posterior median.", source = "official_document"),
      result("biomass", "relative_spawning_biomass", 2024, .91, "ratio", "DFO 2026/006 p. 13",
             note = "Posterior median of B/B0.", source = "official_document"))
  } else {
    i <- match(code, c("HG", "CC", "WCVI"))
    cite <- function(n) paste("DFO 2026/014 Table", n)
    index <- tab(2 + i, 4, 2016:2025)
    # Calibrate the open age-3 symbols against the 0.05 and 0.20 kg gridlines.
    y <- reports$circles[[code]]
    y0 <- c(281, 860, 1438)[i]
    kg <- round(.05 + (y0 - y) * .15 / 205, 3)
    stopifnot(max(abs(kg[1:67] - weight[[3]])) < .0021)
    inputs <- rbind(inputs, maturity(),
      obs("index", "relative_biomass_index", "index_scale", index[[1]], NA, index[[2]],
          "tonnes", cite(i + 2), survey = "Dive spawn survey", note = "Unscaled by q."),
      obs("weight", "weight_at_age", "kg_per_fish", reports$circles$year, 3, kg,
          "kg/fish", "DFO 2026/014 Figure 3", source = "digitized",
          conversion = "Open circle centres, linear kg axis, rounded to 0.001 kg.",
          note = "Annual seine means, including any DFO imputations. No smoothing."))
    parameters <- trimws(unlist(strsplit(reports$sca$pages[17:18], "\n")))
    param <- function(key, type, measure, unit, survey = "") {
      rows <- grep(paste0("^", key, " +[0-9]"), parameters, value = TRUE)
      stopifnot(length(rows) == 3L)
      x <- read.table(text = rows[i])
      x[[1]] <- NA_integer_
      posterior(x, type, measure, unit, cite(i + 5), survey = survey)
    }
    outputs <- rbind(outputs, series(tab, i + 11, i + 8, 2016:2025, "DFO 2026/014"),
      param("M", "parameter", "natural_mortality_parameter", "per year"),
      param("h", "parameter", "steepness", "proportion"),
      param("q1", "parameter", "q", "ratio", "Surface spawn survey"),
      param("q2", "parameter", "q", "ratio", "Dive spawn survey"))
    assumptions <- rbind(assumptions,
      assumption("model", "ages", "2 to 10+", "DFO 2026/014 Table 1 and Figure 3"),
      assumption("mortality", "M", "Estimated annual natural mortality", "DFO 2026/014 p. 4"),
      assumption("survey", "periods", "Surface 1951-1987 and dive 1988-2025", cite(1)),
      assumption("catch", "exclusions", "Spawn on kelp excluded", "DFO 2026/014 p. 4"))
  }

  tables <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                 inputs = inputs, outputs = outputs)
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
    stopifnot(!stock %in% read.csv("database/stocks.csv")$stock_id)
    for (k in names(tables)) {
      path <- file.path("database", paste0(k, ".csv"))
      stopifnot(identical(names(tables[[k]]), names(read.csv(path, nrows = 0))))
    }
    for (k in names(tables)) {
      write.table(tables[[k]], file.path("database", paste0(k, ".csv")), append = TRUE,
                  col.names = FALSE, row.names = FALSE, sep = ",", na = "", qmethod = "double")
    }
  }
  tables
}

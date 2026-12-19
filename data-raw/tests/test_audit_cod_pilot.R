# From the SAIO checkout root, run Rscript data-raw/tests/test_audit_cod_pilot.R.
# Requires the cached reports, FLStocks.RData, pdftools and xml2. No importer
# output or fitted states are used as a substitute for source observations.
source("data-raw/scripts/shared/read_curation_database.R")

cod_ids <- c("dfo_cod_2j3kl_2025", "ices_cod_north_sea_2025")

# Filter both events in a single pass over each working table.
read_cod <- function() {
  read <- .saio_local_tables("database")$read
  tables <- c("assessments", "assumptions", "inputs", "outputs")
  lapply(setNames(tables, tables), read, ids = cod_ids, id_column = "assessment_id")
}

pdf_lines <- function(pages) trimws(unlist(strsplit(pages, "\n", fixed = TRUE)))

# Numeric table with the source's year labels. Require an explicit missing
# token where applicable to guard against shifted columns during extraction.
annual <- function(text, width, years, pattern = "^(19|20)[0-9]{2} +[-.0-9]") {
  rows <- grep(pattern, pdf_lines(text), value = TRUE)
  cells <- strsplit(gsub("[,()]", "", rows), " +")
  stopifnot(all(lengths(cells) == width + 1L))
  x <- do.call(rbind, cells)
  stopifnot(identical(as.integer(x[, 1]), as.integer(years)))
  z <- x[, -1, drop = FALSE]
  z[z %in% c("-", "#N/A")] <- NA_character_
  y <- matrix(as.numeric(z), nrow(z), dimnames = list(x[, 1], NULL))
  stopifnot(sum(is.na(z)) == sum(is.na(y)))
  y
}

# Join on dimensions before comparing. In particular, #N/A cells must be
# absent from the database, never filled with zero or a fitted estimate.
check <- function(rows, metric, unit, x, ages = NA, field = "value",
                  tol = 1e-11) {
  r <- rows[rows$measure == metric, , drop = FALSE]
  stopifnot(ncol(x) == length(ages), !is.null(rownames(x)))
  key <- paste(r$year, r$age)
  expected <- paste(rep(rownames(x), times = ncol(x)), rep(ages, each = nrow(x)))
  idx <- match(expected[!is.na(x)], key)
  label <- paste(metric, field, paste(unique(na.omit(c(r$region, r$survey))), collapse = " "))
  if (anyDuplicated(key) || anyDuplicated(expected) || anyNA(idx) ||
      length(idx) != nrow(r) || !all(r$unit %in% unit) || !nrow(r)) {
    stop(label, " has different keys or units. Expected ", sum(!is.na(x)), ", got ", nrow(r))
  }
  want <- x[!is.na(x)]
  got <- r[[field]][idx]
  bad <- which(is.na(got) | abs(want - got) > tol * abs(want))
  if (length(bad)) {
    j <- bad[1L]
    stop(label, " differs at year and age ", key[idx[j]], ". Source ", want[j],
      ", SAIO ", got[j], " (", length(bad), " differences)")
  }
  invisible(r[idx, , drop = FALSE])
}

setting <- function(a, key) {
  value <- a$value[a$setting == key]
  stopifnot(length(value) == 1L, !is.na(value))
  value
}

audit_northern <- function(db) {
  cache <- "source_cache/dfo_cod_2j3kl/dfo_cod_2j3kl_2025"
  pdf <- pdftools::pdf_text(file.path(cache, "Fs70-5-2026-026-eng.pdf"))
  x <- db$inputs
  a <- db$assumptions
  y <- subset(db$outputs, source_type == "official_table")
  stopifnot(db$assessments$model_family == "xteNCAM", db$assessments$terminal_year == 2024,
    setting(a, "recruitment_age") == "0", setting(a, "age_range") == "0-14",
    all(x$year_basis == "calendar_year"), !any(x$type == "M"),
    all(x$sex[x$type == "maturity"] == "female"))

  # Table 1. The 2J3KL total precedes the Canadian percentage and TAC.
  totals <- strsplit(grep("^(19|20)[0-9]{2} ", pdf_lines(pdf[28:29]), value = TRUE), " +")
  landings <- vapply(totals, function(row) as.numeric(tail(row, 3)[1]), numeric(1))
  names(landings) <- vapply(totals, "[", character(1), 1L)
  stopifnot(identical(names(landings), as.character(1954:2024)))
  check(subset(x, fleet == "Reported landings (2J3KL)"), "total_biomass", "kt",
    as.matrix(landings))
  catch <- annual(pdf[34:35], 15, 1962:2024)
  stopifnot(all(catch[, 1:2] == 0))
  check(subset(x, fleet == "Commercial cod fishery"), "numbers_at_age", "thousand fish",
    catch[, 3:15], 2:14)

  # Tables 6-7. The 2004 biomass is reported in the table, but p. 11
  # omits 2004 from the model input list for both RV series.
  rv <- subset(x, survey == "DFO fall RV survey")
  biomass <- annual(pdf[38], 8, 1983:2024)[, 8, drop = FALSE]
  rv_age <- annual(pdf[39], 13, 1983:2024)
  stopifnot(biomass["2004", 1] == 19795,
    grepl("cod from the fall RV survey [1983\u20132003, 2005\u201320, 2023\u201324]", pdf[16], fixed = TRUE))
  biomass["2004", 1] <- NA
  rv_age["2004", ] <- NA
  check(rv, "numbers_at_age", "mean numbers per tow", rv_age, 2:14)
  check(rv, "total_biomass", "t", biomass)
  stock <- subset(x, type == "weight")
  stopifnot(all(rv$sampling_time == 0.75), all(stock$season == "beginning of year"),
    all(stock$region == "2J3KL"), all(x$season[x$type == "catch_weight"] == "mid-year"))
  check(subset(x, type == "maturity"), "maturity_at_age", "proportion",
    annual(pdf[40:41], 15, 1954:2024), 0:14)
  check(subset(x, type == "weight"), "weight_at_age", "kg/fish",
    annual(pdf[42:43], 15, 1954:2024), 0:14)
  check(subset(x, type == "catch_weight"), "weight_at_age", "kg/fish",
    annual(pdf[44:45], 15, 1954:2024), 0:14)

  # Tables 11-14. Transpose the Smith Sound sample table (ages down rows).
  smith <- subset(x, survey == "Smith Sound acoustic survey")
  s <- annual(pdf[46], 3, c(1995, 1997:2004, 2006:2009))
  check(smith, "total_biomass", "t", s[, 2, drop = FALSE])
  samples <- t(annual(pdf[46], 7, 0:16, "^[0-9]{1,2} +[0-9]"))
  rownames(samples) <- c(1995, 1998:2003)
  check(smith, "numbers_at_age", "fish_sampled", samples, 0:16)
  stopifnot(all(abs(smith$sampling_time - s[as.character(smith$year), 1] / 12) < 1e-6))
  check(subset(x, survey == "2J3KL fixed 5.5-inch gillnet sentinel index"),
    "numbers_at_age", "fish/net", annual(pdf[47], 8, 1995:2024), 3:10)
  juveniles <- annual(pdf[48], 4, c(1958:1965, 1991:2024))
  check(subset(x, survey == "Fleming juvenile survey"), "numbers_at_age", "fish/tow",
    juveniles[, 1:2], 0:1)
  check(subset(x, survey == "Newman Sound juvenile survey"), "numbers_at_age", "fish/tow",
    juveniles[, 3:4], 0:1)

  # DFO 2025/061, printed p. 5 (PDF page 9). Only the three stated values are exact to report
  # precision. The other 28 are digitizations and are not validated here.
  cap <- subset(x, measure == "capelin_biomass_index")
  report <- pdftools::pdf_text(file.path(cache, "Fs70-5-2025-061-eng.pdf"))
  exact <- c("2013" = 668, "2014" = 779, "2024" = 647)
  stopifnot(grepl("2013 (668 kt) and 2014 (779 kt)", gsub("\n", " ", report[9]), fixed = TRUE),
    grepl("In 2024, the biomass index was 647 kt", report[9], fixed = TRUE),
    setequal(cap$year, c(1985:1992, 1996, 1999:2005, 2007:2015, 2017:2019, 2022:2024)),
    all(cap$unit == "kt"), sum(cap$source_type == "digitized") == 28L)
  check(subset(cap, source_type == "official_document"), "capelin_biomass_index", "kt",
    as.matrix(exact))

  # Table 15 gives one pair of landings multipliers per period.
  bounds <- grep("^(19|20)[0-9]{2}", pdf_lines(pdf[49]), value = TRUE)
  limits <- strsplit(setting(a, "catch_bounds"), "; ", fixed = TRUE)[[1]]
  stopifnot(length(bounds) == 10L, length(limits) == length(bounds))
  for (j in seq_along(bounds)) {
    fields <- strsplit(bounds[j], " +")[[1]]
    years <- strsplit(fields[1], "\u2013")[[1]]
    if (length(years) == 2 && nchar(years[2]) == 2) {
      years[2] <- paste0(substr(years[1], 1, 2), years[2])
    }
    stopifnot(grepl(paste(years, collapse = "-"), limits[j], fixed = TRUE),
      identical(as.numeric(tail(fields, 2)),
        as.numeric(strsplit(sub(".*\\[([^]]+).*", "\\1", limits[j]), ", ")[[1]])))
  }

  # Table 16 reports estimates followed by CVs. Compare the estimates to
  # the process parameters recorded as assumptions, not input M.
  stopifnot(grepl("Beverton-Holt", setting(a, "stock_recruitment")),
    any(grepl("standard formulation of the Beverton-Holt", pdf[15:21])),
    grepl("equal across ages 6-14", setting(a, "rv_catchability")),
    grepl("q was constrained to be equal for ages 6 to 14", pdf[16]))
  pars <- pdf_lines(pdf[50])
  for (key in c("natural_mortality", "fishing_mortality")) {
    prefixes <- if (key == "natural_mortality") {
      c("Age correlation in process", "Year correlation in process", "Process error variance",
        "Baseline level of natural mortality", "Effect of the capelin/cod ratio")
    } else c("Age correlation in F", "Year correlation in F", "F variance parameter")
    for (prefix in prefixes) {
      values <- strsplit(pars[startsWith(pars, prefix)], " +")
      stopifnot(length(values) == 1L,
        grepl(tail(values[[1]], 2)[1], setting(a, key), fixed = TRUE))
    }
  }

  # Published totals (including limits) and sums over rounded age cells
  # are different series. Always use the source type to distinguish them.
  tab17 <- annual(pdf[51:52], 15, 1954:2025)
  tab18 <- annual(pdf[53:54], 9, 1954:2024)
  metrics <- c("total_numbers", "recruitment", "total_biomass", "SSB", "Zbar", "Mbar", "Fbar")
  units <- c(rep("million fish", 2), "kt", "kt", rep("yr-1", 3))
  for (j in seq_along(metrics)) {
    z <- if (j <= 4) tab17 else tab18
    col <- 3 * (if (j <= 4) j - 1 else j - 5)
    for (k in 1:3) {
      check(y, metrics[j], units[j], z[, col + k, drop = FALSE],
        if (j == 2) 0 else NA, c("value", "lwr", "upr")[k])
    }
  }
  stopifnot(all(y$age_group[y$measure %in% c("Zbar", "Mbar", "Fbar")] == "5+"))
  metrics <- c("numbers_at_age", "biomass_at_age", "mature_biomass_at_age",
    "total_mortality_at_age", "natural_mortality_at_age", "fishing_mortality_at_age")
  units <- c("million fish", "kt", "kt", rep("yr-1", 3))
  for (j in seq_along(metrics)) {
    p <- 55 + 2 * (j - 1)
    z <- annual(pdf[p:(p + 1)], 15, if (j <= 3) 1954:2025 else 1954:2024)
    check(y, metrics[j], units[j], z, 0:14)
    if (j == 1) {
      check(subset(db$outputs, source_type == "derived_source_output"), "total_numbers",
        "million fish", as.matrix(rowSums(z)))
    }
    if (j == 6) stopifnot(all(z[, 1:2] == 0))
  }
}

audit_shelf <- function(db) {
  cache <- "source_cache/ices_cod_north_sea/ices_cod_north_sea_2025"
  pdf <- pdftools::pdf_text(file.path(cache, "WGNSSK_2025_cod_autumn.pdf"))
  x <- db$inputs
  y <- db$outputs
  a <- db$assumptions
  regions <- c("Northwestern", "Southern", "Viking")
  codes <- c("NW", "SO", "VI")
  text <- pdf_lines(pdf)
  starts <- grep("^Table 4[.][0-9]+[a-d]?[.]", text)
  tab <- function(no, j = NULL) {
    pos <- which(startsWith(text[starts], paste0("Table 4.", no, ".")))
    stopifnot(length(pos) == 1)
    z <- text[(starts[pos] + 1):(starts[pos + 1] - 1)]
    if (is.null(j)) return(z)
    idx <- c(match(regions, z), length(z) + 1L)
    stopifnot(all(diff(idx) > 0))
    z[idx[j]:(idx[j + 1] - 1)]
  }
  stopifnot(db$assessments$model_family == "multistock SAM",
    db$assessments$terminal_year == 2025, setting(a, "plus_group") == "7",
    setting(a, "recruitment_age") == "1", all(x$year_basis == "calendar_year"))
  fleet <- subset(x, fleet == "commercial")
  catch <- annual(tab("2c"), 7, 1983:2024)
  land <- annual(tab("2a"), 7, 1983:2024)
  check(fleet, "numbers_at_age", "thousand_fish", catch, 1:7)
  check(fleet, "landings_numbers_at_age", "thousand_fish", land, 1:7)
  ratio <- check(fleet, "landings_fraction_at_age", "proportion", land / catch, 1:7)
  stopifnot(all(ratio$source_type == "reconstructed_source_input"))
  weights <- c("landings_weight_at_age", "discard_weight_at_age", "weight_at_age")
  for (j in 1:3) {
    check(fleet, weights[j], "kg_per_fish", annual(tab(paste0("4", letters[j])), 7,
      1983:2024), 1:7)
  }
  check(subset(x, type == "M"), "natural_mortality_at_age", "per_year",
    annual(tab("5c"), 7, 1983:2022), 1:7)

  # Two distinct composition series in section 4.2.1.3. Preserve rounding.
  auxiliary <- function(n) {
    pattern <- paste0("^(19|20)[0-9]{2}( +[0-9.]+){", n, "}$")
    annual(pdf[10:12], n, 1995:2024, pattern)
  }
  q <- auxiliary(4)
  prop <- auxiliary(3)
  for (j in 1:4) {
    check(subset(fleet, is.na(region) & season == paste0("Q", j)),
      "landings_proportion", "proportion", q[, j, drop = FALSE])
  }

  # The export script supplies Q1 and Q34 timing. The three recruitment
  # series have already been shifted forward to age 1 in Table 4.6c.
  export <- readLines(file.path(cache, "official_index_output.R"), warn = FALSE)
  stopifnot(any(grepl("toy=0.25/2", export, fixed = TRUE)),
    any(grepl("toy=1.5/2", export, fixed = TRUE)))
  index <- function(id, region_name, season_name, timing, values, ages) {
    obs <- subset(x, survey == id & season == season_name & region %in% region_name)
    stopifnot(all(obs$sampling_time == timing),
      as.numeric(setting(subset(a, survey == id), "sampling_time")) == timing)
    check(obs, "numbers_at_age", "survey_index", values[, ages, drop = FALSE], ages)
    check(obs, "log_index_sd", "log_index",
      values[, ages + length(ages), drop = FALSE], ages)
  }
  index("Survey_Q34", NA, "Q3+Q4", 0.75, annual(tab("6b"), 14, 1992:2024), 1:7)
  rec <- annual(tab("6c"), 6, 1993:2025)
  for (j in 1:3) {
    r <- subset(x, region == regions[j])
    check(subset(r, type == "weight"), "weight_at_age", "kg_per_fish",
      annual(tab("5a", j), 7, 1983:2025), 1:7)
    check(r, "maturity_at_age", "proportion", annual(tab("5b", j), 7, 1983:2025), 1:7)
    check(subset(r, season == "Q1" & fleet == "commercial"),
      "landings_proportion", "proportion", prop[, j, drop = FALSE])
    index(paste0("Survey_Q1_", codes[j]), regions[j], "Q1", 0.125,
      annual(tab("6a", j), 14, 1983:2025), 1:7)
    index(paste0("Survey_Rec_", codes[j]), regions[j], "forward_shifted_Q3+Q4", 0,
      rec[, c(j, j + 3)], 1)
  }

  # Read the published configuration with the fleet order from Table 4.7c.
  config <- tab("7a")
  key <- function(name) {
    at <- match(paste0("$", name), config)
    rest <- config[(at + 1):length(config)]
    rows <- head(rest, which(startsWith(rest, "$"))[1] - 1)
    gsub(" +", " ", grep("^[-0-9 ]+$", rows, value = TRUE))
  }
  fleets <- strsplit(grep("^(Catch |Survey_|AUX_)", tab("7c"), value = TRUE), " +")
  ids <- vapply(fleets, "[", character(1), 1)
  stopifnot(length(ids) == 10, ids[1] == "Catch")
  ids[1] <- "commercial"
  for (name in c("keyLogFpar", "keyVarObs", "keyCorObs")) {
    recorded <- subset(a, setting == name)
    actual <- recorded$value[match(ids, ifelse(is.na(recorded$survey),
      recorded$fleet, recorded$survey))]
    stopifnot(identical(actual, key(name)))
  }
  stopifnot(key("keyLogFsta")[1] == setting(a, "state_sharing"),
    key("keyVarF")[1] == setting(subset(a, component == "F"), "process_variance_sharing"),
    key("keyVarLogN") == setting(subset(a, component == "N"), "process_variance_sharing"))
  for (name in c("stockRecruitmentModelCode", "stockWeightModel", "matureModel", "mortalityModel")) {
    stopifnot(length(key(name)) == 1L,
      any(grepl(paste0(name, "=", key(name)), a$value, fixed = TRUE)))
  }

  # Match the original technical-service objects by their substock labels.
  # Restrict fishing mortality to the years in the final-run Table 4.8.
  env <- new.env()
  load(file.path(dirname(cache), "ices_selectivity_2026", "FLStocks.RData"), env)
  stocks <- env[["cod.27.46a7d20"]]
  labels <- vapply(stocks, attr, character(1), "name")
  sums <- list()
  for (j in 1:3) {
    label <- paste(c("Northwest", "South", "Viking")[j], "sub-stock (WGNSSK 2025)")
    k <- grep(label, labels, fixed = TRUE)
    stopifnot(length(k) == 1L)
    stock <- stocks[[k]]
    r <- subset(y, region == regions[j])
    measures <- c("numbers_at_age", "fishing_mortality_at_age", "natural_mortality_at_age")
    for (h in 1:3) {
      years <- if (h == 2) 1983:2024 else 1983:2025
      z <- attr(stock, c("stock.n", "harvest", "m")[h])
      attr(z, "class") <- NULL
      stopifnot(identical(dimnames(z)[[1]], as.character(1:7)),
        prod(dim(z)[-(1:2)]) == 1L)
      z <- drop(z)
      native <- t(z[, as.character(years)])
      reported <- annual(tab(c("9", "8", "13")[h], j), if (h == 3) 7 else 8, years)
      stopifnot(all(abs(native - reported[, 1:7]) <= if (h == 1) 0.5 else 0.0005))
      check(subset(r, source_type == "native_model"), measures[h],
        if (h == 1) "thousand_fish" else "per_year", native, 1:7)
      if (h == 1) {
        sums[[j]] <- as.matrix(rowSums(native))
        check(r, "total_numbers", "thousand_fish", sums[[j]])
      }
    }

    # SAG supplies the annual points and limits except for catch limits,
    # which only appear in Table 4.14. Do not assume missing limits are zero.
    file <- paste0("SAG_2025_", tolower(regions[j]), "_", 19660 + j, ".xml")
    doc <- xml2::read_xml(file.path(cache, file))
    tag <- function(name) xml2::xml_text(xml2::xml_find_first(doc, paste0("//", name)))
    stopifnot(tag("AssessmentYear") == "2025", tag("StockCode") == "cod.27.46a7d20",
      tag("Purpose") == "Advice", startsWith(tag("AssessmentComponent"), regions[j]),
      tag("Fage") == "2-4", tag("RecruitmentAge") == "1",
      all(r$age_group[r$measure == "Fbar"] == "2-4"))
    fish <- xml2::xml_find_all(doc, "//Fish_Data")
    field <- function(name) as.numeric(xml2::xml_text(xml2::xml_find_first(fish, name)))
    yr <- field("Year")
    fields <- c("Recruitment", "TBiomass", "StockSize", "Catches", "FishingPressure")
    measures <- c("recruitment", "total_biomass", "SSB", "predicted_catch", "Fbar")
    units <- c("thousand_fish", "tonnes", "tonnes", "tonnes", "per_year")
    block <- tab("14", j)
    block <- sub("^(2025 +[0-9]+( +[0-9]+){8})$", "\\1 #N/A #N/A #N/A #N/A #N/A #N/A", block)
    tab14 <- annual(block, 15, 1983:2025)
    for (h in 1:5) {
      for (b in 1:3) {
        column <- c("value", "lwr", "upr")[b]
        ref <- tab14[, (h - 1) * 3 + b, drop = FALSE]
        if (h == 4 && b > 1) {
          if (all(is.na(r[[column]][r$measure == "predicted_catch"]))) next
        } else {
          sag <- field(paste0(c("", "Low_", "High_")[b], fields[h]))
          stopifnot(identical(sag[match(1983:2025, yr)], as.numeric(ref)))
        }
        check(r, measures[h], units[h], ref, if (h == 1) 1 else NA, column)
      }
    }
  }
  check(subset(y, is.na(region)), "total_numbers", "thousand_fish", Reduce("+", sums))
}

audit_cod <- function(db) {
  by_event <- function(id) lapply(db, function(z) z[z$assessment_id == id, , drop = FALSE])
  audit_northern(by_event(cod_ids[1]))
  audit_shelf(by_event(cod_ids[2]))
  cat("Northern and Northern Shelf cod checks passed against the 2025 production sources.\n")
}

audit_cod(read_cod())

# Read only the historical bars in MFRI's 2026 English report. Figure 15
# is an embedded 1728 x 1152 PNG. These coordinates are image-edge pixels
# from the top left, with y increasing downwards. Each age has its own scale.
tusk_stock_weights <- function(path) {
  report <- xml2::read_html(path)
  image <- xml2::xml_find_all(report, "//*[@id='fig-surveyweight']//img")
  stopifnot(length(image) == 1L)
  uri <- xml2::xml_attr(image, "src")
  stopifnot(startsWith(uri, "data:image/png;base64,"))
  rgb <- round(255 * png::readPNG(base64enc::base64decode(
    sub("^data:image/png;base64,", "", uri))))
  stopifnot(identical(dim(rgb), c(1152L, 1728L, 3L)))
  pixel <- rgb[, , 1] * 65536 + rgb[, , 2] * 256 + rgb[, , 3]
  # Repeating 12-colour cohort cycle, starting at the 1975 cohort.
  colours <- strtoi(c("A6CEE3", "1F78B4", "B2DF8A", "33A02C", "FB9A99", "E31A1C",
    "FDBF6F", "FF7F00", "CAB2D6", "6A3D9A", "FFFF99", "B15928"), 16L)
  # Labelled grid lines, their values in grams, and the black mean line.
  axes <- data.frame(
    age = 2:10,
    top = c(17.2, 42.8, 73.7, 79.3, 372.4, 403.7, 455.4, 436.2, 716.7),
    bottom = c(336.5, 329.4, 326.1, 319.2, 640.3, 668.8, 644.7, 669.3, 975.7),
    high = c(80, 150, 300, 500, 800, 1000, 1200, 1750, 3200),
    low = c(20, 50, 100, 200, 400, 500, 800, 1000, 2000),
    mean_y = c(174.6, 181.7, 214.8, 217.2, 547.7, 511.8, 527.0, 537.6, 879.8)
  )
  result <- lapply(seq_len(nrow(axes)), function(i) {
    p <- axes[i, ]
    # The 1985 and 2025 ticks are 290.4 pixels apart.
    first_x <- c(142.3, 561.6, 981.0, 1400.3)[(i - 1L) %% 4L + 1L]
    rows <- c(18L, 364L, 709L)[(i - 1L) %/% 4L + 1L] + 0:322
    rate <- (p$high - p$low) / (p$bottom - p$top)
    weight <- function(year) {
      x <- round(first_x + (year - 1985) * 290.4 / 40)
      shade <- colours[(year - p$age - 1975L) %% 12L + 1L]
      # Adjacent bars overlap. Use the unobscured left strip. Require the
      # full-width scan to find the same endpoint for this cohort colour.
      edge <- function(cols, minimum) {
        y <- rows[rowSums(pixel[rows, cols] == shade) >= minimum]
        if (length(y) < 2L) return(NA_real_)
        if (max(y) < p$mean_y) return(min(y) - 1L)
        if (min(y) > p$mean_y) return(max(y))
        NA_real_
      }
      a <- edge(x + (-6:-2), 3L)
      b <- edge(x + (-8:9), 2L)
      if (!is.finite(a) || !identical(a, b)) return(NA_real_)
      round(p$high - (a - p$top) * rate)
    }
    years <- 1985:2025
    data.frame(year = years, age = p$age,
      value = vapply(years, weight, numeric(1L)))
  })
  out <- do.call(rbind, result)
  out <- out[is.finite(out$value), ]
  stopifnot(nrow(out) == 357L, all(out$value > 0), !anyDuplicated(out[c("age", "year")]))
  out
}

tusk_evidence <- function(cache, assessment_id, sag) {
  pdf <- file.path(cache, "ICES_advice_2026_30932444.pdf")
  advice <- pdftools::pdf_text(pdf)
  stopifnot(grepl("catch-at-age data and survey data from Division 5.a", advice[2], fixed = TRUE),
    grepl("Natural mortality is set at 0.15 for all ages in all years.", advice[3], fixed = TRUE),
    grepl("Stock[[:space:]]+weights from Icelandic groundfish survey", advice[3]),
    grepl("95% confidence intervals", advice[7], fixed = TRUE))
  # Last printed column, irrespective of thousands grouping in other cells.
  area_landings <- function(page) {
    rows <- grep("^[12][0-9]{3}[*]{0,2} +",
      trimws(strsplit(advice[page], "\n")[[1L]]), value = TRUE)
    yr <- as.integer(substr(rows, 1L, 4L))
    val <- sub("^.*  +([0-9]+(?: [0-9]{3})?)$", "\\1", rows, perl = TRUE)
    val <- as.numeric(gsub(" ", "", val))
    stopifnot(identical(yr, 1973:2025), all(is.finite(val)), all(val >= 0))
    val[yr >= 1979]
  }
  ice <- area_landings(5L)
  grn <- area_landings(6L)
  y <- 1979:2025
  gap <- sag$Catches[match(y, sag$Year)] - ice - grn
  stopifnot(sum(gap == 0) == 34L, sum(abs(gap) == 1) == 8L,
    identical(y[gap == grn], 2025L), tail(grn, 1L) == 457, tail(ice, 1L) == 2105)
  weights <- tusk_stock_weights(file.path(cache, "MFRI_tusk_2026_technical_report.html"))
  cite <- "ICES Advice 2026, usk.27.5a14, doi:10.17895/ices.advice.30932444"
  input <- function(type, measure, basis, region, year, age, value, unit, reference,
                    notes, fleet = NA_character_, survey = NA_character_,
                    source_type = "official_table", transformation = NA_character_) {
    data.frame(assessment_id, type, measure, basis, fleet, survey, sex = NA_character_,
      region, season = NA_character_, year,
      year_basis = ifelse(is.na(year), NA_character_, "calendar_year"),
      age, value, unit, sampling_time = NA_real_, source_type,
      source_reference = reference, transformation, notes, observation_id = NA_character_,
      length_bin = NA_real_, length_bin_lower = NA_real_, length_bin_upper = NA_real_,
      sample_size = NA_real_, age_error = NA_character_, partition = NA_character_,
      weight_bin = NA_real_)
  }
  landings <- function(region, number, value, role) {
    input("catch", "landings_biomass", "biomass", region, y, NA_integer_, value, "tonnes",
      paste0(cite, ", pp. 2-3 and Table ", number, ", Total"),
      paste(role, ifelse(y == 2025L, "Preliminary.", ""),
        "Official regional total. The combined summary differs in some years."),
      fleet = "International commercial landings")
  }
  rbind(
    landings("ICES Division 5.a", 8L, ice,
      "Source landings for the Icelandic catch-at-age data. No separate biomass likelihood established."),
    landings("ICES Subarea 14", 9L, grn,
      "Total catch landed in East Greenland. No age allocation reported."),
    input("M", "natural_mortality_at_age", "per_year", "ICES Division 5.a and Subarea 14",
      NA_integer_, 1:10, 0.15, "per year", paste0(cite, ", Table 5. MFRI 2026 Figures 20-22."),
      "Fixed for all ages in all years. Age 10 denotes the terminal group."),
    input("weight", "weight_at_age", "g_per_fish", "ICES Division 5.a",
      weights$year, weights$age, weights$value, "g",
      "MFRI 2026 English technical report, Figure 15, stock weights by age and cohort",
      paste("Icelandic March groundfish survey stock weight used for spawning biomass.",
        "Age 10 is the terminal panel. No age-1 panel. Approximate readings to whole grams.",
        "One pixel spans 0.19 to 4.64 g depending on age."),
      survey = "Icelandic spring groundfish survey G3239", source_type = "digitized",
      transformation = "Read bar endpoints on the age-specific gram axis. Omitted unresolved overlaps.")
  )
}

tusk_candidate <- function(candidate) {
  stopifnot(nrow(candidate) == 1L, candidate$candidate_id == "ICES:usk.27.5a14")
  candidate$matched_stock_id <- "ices_tusk_5a14"
  candidate$match_status <- "matched"
  candidate$import_status <- "partial"
  candidate$eligibility <- "eligible"
  candidate$catch_age_evidence <- paste(
    "ICES Advice 2026 p. 2 confirms SAM uses Division 5.a catch at age and Subarea 14 total landed tonnes.",
    "Tables 8 and 9 give the regional landings. The native catch-at-age matrix is unresolved.")
  candidate$survey_age_evidence <- paste(
    "ICES Advice 2026 Table 5 identifies three Icelandic surveys, G3239, G4493 and N2702.",
    "MFRI Figures 20-22 show fits by age. No Subarea 14 survey inputs were identified.")
  candidate$weights_evidence <- paste(
    "The March groundfish survey supplies stock weights for spawning biomass.",
    "MFRI Figure 15 gives digitized Division 5.a weights for ages 2-10 with gaps.",
    "The production catch weight matrix is unresolved.")
  candidate$maturity_evidence <- "ICES Advice 2026 Table 5 identifies autumn survey maturity. Annual values remain unresolved."
  candidate$mortality_evidence <- "ICES Advice 2026 Table 5 fixes M at 0.15 per year for all ages and years."
  candidate$timing_evidence <- "March spring and April gillnet surveys, plus an autumn survey. Exact model fractions of year remain unresolved."
  candidate$output_evidence <- paste(
    "Standard Graphs key 22530 reports total biomass, SSB, age-1 recruitment and Fbar ages 7-10.",
    "ICES Advice 2026 Table 10 establishes 95% intervals for recruitment, SSB and Fbar.",
    "No N-at-age or F-at-age surfaces were recovered.")
  url <- "https://ndownloader.figshare.com/files/65495892"
  if (!grepl(url, candidate$detailed_source_url, fixed = TRUE))
    candidate$detailed_source_url <- paste(candidate$detailed_source_url, url, sep = "; ")
  candidate$review_date <- "2027-01-01"
  candidate$decision_reason <- paste(
    "The English 2026 report and ICES advice verify the combined unit, official age-specific biology,",
    "the separate roles of the two areas and assessment outputs. Input and output coverage remains partial.")
  candidate$notes <- paste(
    "Keep the current 5.a and 14 stock. Preserve the official regional landings separately.",
    "The 2025 regional sum of 2562 t differs from the 3019 t assessment summary.",
    "The 2026 reported estimates are forecasts.")
  candidate
}

# Digitized points from the official 2024 XSA, distinct from projections.
redfish_xsa_history <- function(pdf) {
  con <- file(pdf, "rb")
  on.exit(close(con))
  stopifnot(as.character(openssl::sha256(con)) ==
    "759c9e93a5ca620bee1eb5c440d7badd70e696f2ae2261d6b93df53c36792d3b")

  # Read the 35 annual vertices directly from each embedded PDF line.
  # Offsets are zero-based and specific to the report revision above.
  paths <- function(offset, bytes, left, bottom, width, height) {
    seek(con, offset, origin = "start")
    txt <- rawToChar(memDecompress(readBin(con, "raw", bytes), type = "gzip"))
    txt <- gsub("\r", "", txt, fixed = TRUE, useBytes = TRUE)
    pattern <- "[0-9.]+ [0-9.]+ m\n(?:[0-9.]+ [0-9.]+ l\n){34}"
    strokes <- regmatches(txt, gregexpr(pattern, txt, perl = TRUE, useBytes = TRUE))[[1]]
    vapply(strokes, function(s) {
      p <- matrix(scan(text = gsub("[lm]", "", s), quiet = TRUE), ncol = 2, byrow = TRUE)
      # The labelled axis endpoints are 1988 and 2024.
      years <- 1988 + 36 * (p[, 1] - left) / width
      stopifnot(max(abs(years - 1989:2023)) < 0.025)
      (p[, 2] - bottom) / height
    }, numeric(35), USE.NAMES = FALSE)
  }

  # Figures 7.4 and 7.5 have two y axes. Each historical series is
  # followed by its horizontal mean. Figure 7.6 has a single axis.
  b <- paths(4782770, 1781, 35.845, 26.677, 263.16, 165.6)
  s <- paths(4785926, 1807, 34.165, 28.597, 268.56, 163.68)
  r <- paths(4787949, 1232, 43.045, 25.597, 275.88, 167.64)
  check_mean <- function(lines, col, scale, tol) {
    x <- lines[, col] * scale
    stopifnot(all(x > 0), max(abs(mean(x) - lines[, col + 1] * scale)) < tol)
    x
  }
  biomass <- check_mean(b, 1, 250, 0.2)
  abundance <- check_mean(b, 3, 1200, 1)
  ssb <- check_mean(s, 1, 90, 0.1)
  fbar <- check_mean(s, 3, 0.7, 0.001)
  recruits <- check_mean(r, 1, 450, 0.4)

  # Check all common points against the full 35-year curve in the
  # retrospective figure (7.3). Peels end earlier and are never used.
  stopifnot(all(ssb < biomass), all(recruits < abundance),
    max(abs(biomass - 250 * paths(4774155, 1519, 38.725, 28.477, 280.2, 164.76))) < 0.3,
    max(abs(ssb - 100 * paths(4775890, 1639, 34.765, 28.597, 284.16, 163.68))) < 0.1,
    max(abs(fbar - 0.7 * paths(4777745, 1488, 35.725, 28.597, 283.2, 163.68))) < 0.001,
    max(abs(recruits - 450 * paths(4781057, 1497, 38.725, 26.557, 280.2, 166.68))) < 0.3)

  annual <- function(type, measure, value, unit, panel, description,
                     sex = "", age = NA_integer_, group = "") {
    data.frame(assessment_id = "nafo_redfish_3m_2024", type = type, measure = measure,
      fleet = "", survey = "", sex = sex, region = "NAFO Division 3M", season = "",
      year = 1989:2023, age = age, age_group = group, value = value,
      se = NA_real_, lwr = NA_real_, upr = NA_real_, unit = unit,
      source_type = "digitized",
      source_reference = paste("NAFO SCS Doc. 24/16 Rev., Figure", panel),
      notes = paste("Digitized fields: value. 2024 XSA vector curve.", description,
        "No intervals. See stock review for resolution and checks."),
      scenario = "", stringsAsFactors = FALSE)
  }
  rbind(
    annual("biomass", "total_biomass", round(biomass, 1), "kt", "7.4, p. 160, left axis",
      "Biomass at ages 4+ in thousands of tonnes.", group = "4+"),
    annual("population", "total_numbers", round(abundance), "million fish", "7.4, p. 160, right axis",
      "Abundance at ages 4+.", group = "4+"),
    annual("biomass", "SSB", round(ssb, 1), "kt", "7.5, p. 161, left axis",
      "Female spawning biomass in thousands of tonnes.", sex = "female"),
    annual("mortality", "Fbar", round(fbar, 3), "per year", "7.5, p. 161, right axis",
      "Average F at ages 6-16. Weighting not stated.", group = "6-16"),
    annual("recruitment", "recruitment", round(recruits), "million fish", "7.6, p. 161",
      "Recruitment at age 4.", age = 4L))
}

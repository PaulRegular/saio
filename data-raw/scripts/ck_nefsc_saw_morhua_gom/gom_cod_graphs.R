# Embedded indexed images in the production M02 model supplement.
gom_cod_graphs <- function(pdf, table1) {
  con <- file(pdf, "rb")
  on.exit(close(con))
  stopifnot(as.character(openssl::sha256(con)) ==
    "e957700483033d7962306b1b3e4a1402b3c37b88451c4c6184f38913fe364119")
  panel <- function(offset, bytes, height = 1800L, width = 2100L) {
    seek(con, where = offset, origin = "start")
    raw <- memDecompress(readBin(con, "raw", bytes), type = "gzip")
    stopifnot(length(raw) == height * width)
    matrix(raw, height, width, byrow = TRUE)
  }

  # Pixel positions are zero-based. Each year has a teal M02_2019 marker
  # 16 pixels across. Exclude the thin connecting lines and red 2018 series.
  years <- 1982:2019
  markers <- function(img, teal, ticks, labels, x = c(567.5, 1680.5)) {
    cols <- round(x[1] + (years - 1990) * diff(x) / 30)
    y <- vapply(cols, function(col) {
      ink <- which(rowSums(img[, col + 1 + (-9:9)] == teal) >= 13L) - 1
      stopifnot(length(ink) >= 10L, diff(range(ink)) <= 15L)
      mean(range(ink))
    }, numeric(1))
    labels[1] + (y - ticks[1]) * diff(labels) / diff(ticks)
  }
  # Calibrate on the named horizontal grid lines and 1990/2020 year ticks.
  biomass <- markers(panel(163739, 45656), 121, c(1309.5, 228.5), c(10000, 40000))
  ssb <- markers(panel(214676, 46094), 113, c(1662.5, 187.5), c(0, 25000))
  rec <- markers(panel(266038, 43887), 118, c(1620.5, 179.5), c(0, 30000))
  f <- markers(panel(315165, 51072), 116, c(1376.5, 405.5), c(.5, 2), c(527.5, 1679.5))
  # Verify Figure 3 against the unadjusted Table 1 series. Retain the
  # actual table where available. Tolerances allow 2 pixels and printing.
  point <- function(measure) table1$value[table1$measure == measure]
  stopifnot(max(abs(tail(ssb, 8) - point("SSB"))) < 35,
            max(abs(tail(rec, 8) - point("recruitment"))) < 43,
            max(abs(tail(f, 8) - point("fishing_mortality_at_age"))) < .009)

  # Figure 5.23 has a black border for each segment. Read the lower
  # edges of purple (2), blue (3), cyan (4), then the top of the stack.
  # Thin older bands cannot be separated consistently. Keep 4+ combined.
  bar <- panel(1214932, 8157, 910, 757)
  stopifnot(identical(which(bar[, 71] != 0) - 1L, c(132L,249L,366L,482L,599L,716L,833L)))
  n <- vapply(round(seq(99, 661, length.out = length(years))), function(col) {
    px <- bar[, col + 1]
    boundary <- vapply(c(26, 48, 44), function(k) max(which(px == k)), numeric(1))
    top <- min(which(px != 0 & seq_along(px) > 130L)) - 1
    edges <- c(833, boundary, top)
    stopifnot(all(diff(edges) < 0), all(px[edges + 1] == 51))
    c(-diff(edges), 833 - top) * 60000 / 701
  }, numeric(5))
  # The black age-1 bar and the higher-resolution recruitment plot
  # independently identify the units and confirm the year alignment.
  stopifnot(max(abs(n[1, ] - rec)) < 110, all(ssb < biomass))

  series <- function(measure, value, page, note, type = "population",
                     unit = "thousand fish", age = NA_integer_, age_group = "") {
    x <- table1[rep(1L, length(value)), ]
    x$year <- years[seq_along(value)]
    x$type <- type
    x$measure <- measure
    x$age <- age
    x$age_group <- age_group
    x$unit <- unit
    x$value <- value
    x$source_type <- "digitized"
    x$source_reference <- paste("NOAA 2021_COD_GM.zip, 2021_COD_GOM_M02MODEL_SUPPLEMENT.pdf,", page)
    x$notes <- paste("Digitized fields: value. M02, terminal year 2019, unadjusted.", note)
    x
  }
  bars <- "Figure 5.23, PDF p. 35"
  precision <- "One pixel is about 86 thousand fish. Rounded to 10 thousand."
  # Use the more precise recruitment series for the same age-1 state.
  age1 <- series("numbers_at_age", round(rec, -1), "Figure 3.3, PDF p. 4",
                 "Age-1 recruits. Teal series, about 21 thousand fish per pixel. Rounded to 10 thousand.", age = 1L)
  last <- age1$year >= 2012L
  age1$value[last] <- point("recruitment")
  age1$source_type[last] <- "official_table"
  age1$source_reference[last] <- unique(table1$source_reference)
  age1$notes[last] <- "Age-1 recruitment is the first age of the population. Same estimate as Table 1 recruitment."
  rbind(
    series("total_biomass", round(biomass, -1), "Figure 3.1, PDF p. 2",
      "Teal series, about 28 tonnes per pixel. Rounded to 10 tonnes.", "biomass", "tonnes"),
    series("SSB", round(head(ssb, 30), -1), "Figure 3.2, PDF p. 3",
      "Teal series, about 17 tonnes per pixel. Rounded to 10 tonnes.", "biomass", "tonnes"),
    series("recruitment", round(head(rec, 30), -1), "Figure 3.3, PDF p. 4",
      "Teal series, about 21 thousand fish per pixel. Rounded to 10 thousand.", "recruitment", age = 1L),
    series("fishing_mortality_at_age", round(head(f, 30), 3), "Figure 3.4, PDF p. 5",
      "Fully selected F, not an individual age. Teal series, about 0.0015 per pixel. Rounded to 0.001.",
      "mortality", "year^-1", age_group = "Fully selected"),
    series("total_numbers", round(n[5, ], -1), bars, paste("Top of stack, ages 1-9+.", precision)),
    age1,
    series("numbers_at_age", round(n[2, ], -1), bars, paste("Purple age-2 band.", precision), age = 2L),
    series("numbers_at_age", round(n[3, ], -1), bars, paste("Blue age-3 band.", precision), age = 3L),
    series("numbers_at_age", round(n[4, ], -1), bars,
      paste("Ages 4 to 9+ from lower edge of cyan band to stack top. Older bands overlap.", precision),
      age_group = "4+")
  )
}

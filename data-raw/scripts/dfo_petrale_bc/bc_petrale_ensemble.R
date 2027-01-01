# Research Document 2026/068. Run from the SAIO root. Figure coordinates
# below refer to pixels in the original embedded rasters, numbered from 1.
source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)

bc_petrale_research_outputs <- function(
    report = "source_cache/dfo_petrale_bc/dfo_petrale_bc_2024/Fs70-5-2026-068-eng.pdf") {
  file <- file(report, "rb")
  on.exit(close(file))
  stopifnot(as.character(openssl::sha256(file)) ==
    "67dd3cacdd028addaf0abbd0c916d0320adafce5d65d1d4098169b90eac18491")
  url <- "https://publications.gc.ca/collections/collection_2026/mpo-dfo/fs70-5/Fs70-5-2026-068-eng.pdf"
  row <- function(...) pacific_database_row("outputs", assessment_id = "dfo_petrale_bc_2024",
                                             region = "BC coast", ...)
  stream <- function(offset, bytes) {
    seek(file, offset, origin = "start")
    readBin(file, "raw", bytes)
  }
  raster <- function(offset, bytes, h, w, channels) {
    z <- as.integer(memDecompress(stream(offset, bytes), type = "gzip"))
    stopifnot(length(z) == h*w*channels)
    aperm(array(z, c(channels, w, h)), c(3, 2, 1))
  }
  # Figures 43, 48, 50, 51. The first uses palette indices, 48 and 51
  # use RGB, and the JPEG in Fig. 50 contains only 480 x 350 pixels.
  b <- raster(2371467, 9287, 610, 1086, 1)[,,1]
  r <- raster(2413322, 67481, 624, 1066, 3)[,,1]
  f <- round(255 * jpeg::readJPEG(stream(2481562, 17262))[,,1])
  scatter <- raster(2514711, 47384, 546, 1311, 3)

  # Tick calibration. All axes are linear. Fit the plots' year grids from
  # the printed ticks. No values are interpolated between adjacent years.
  fit <- function(a, b, points) {
    line <- stats::coef(stats::lm(b ~ a))
    as.numeric(line[1] + line[2] * points)
  }
  years <- 1938:2023
  ticks <- c(seq(1938, 2013, 15), 2023)
  xb <- fit(c(ticks[-7], 2024), c(137,293,449,606,762,918,1032), 1938:2024)
  xr <- fit(ticks, c(123,279.5,435,592,748,905,1009), years)
  xf <- fit(ticks, c(60,130,200,269,339,409,455), years)
  stopifnot(identical(which(b[555,] < 90), c(137L,293L,449L,606L,762L,918L,1032L)),
            identical(which(b[,85] < 90), c(177L,357L,536L)),
            all(r[553,round(xr[match(ticks, years)])] < 240),
            all(f[317,c(60,130,200,269,339,409,455)] < 165))

  # Score the hollow point symbol at half-pixel steps along each year.
  # Matching the circumference avoids mistaking steep line segments for
  # the centres of the plotted points. All years have their own marker.
  markers <- function(mask, x, radius, min_score) {
    vapply(x, function(xx) {
      cols <- round(xx) + (-ceiling(radius):ceiling(radius))
      pos <- which(mask[, cols], arr.ind = TRUE)
      pos <- pos[pos[,1] < nrow(mask)*.865, , drop = FALSE]
      u <- cols[pos[,2]] - xx
      v <- pos[,1]
      candidates <- seq(min(v), max(v), by = .5)
      radius_grid <- sqrt(outer(u^2, rep(1, length(candidates))) +
                            outer(v, candidates, "-")^2)
      score <- colSums(exp(-((radius_grid - radius)/.71)^2))
      stopifnot(max(score) > min_score)
      candidates[which.max(score)]
    }, numeric(1))
  }
  by <- markers(b == 4 | b == 0, xb, 3, 6)
  ry <- markers(r < 150, xr, 3.9, 12)
  fy <- markers(f < 125, xf, 1.6, 3)
  # In 2011 the two diverging line strokes score higher than the upper
  # marker. Its top and bottom arcs are at rows 485-486 and 493-494.
  stopifnot(ry[years == 2011] == 495)
  ry[years == 2011] <- 489.5
  tonnes <- function(y) fit(c(177,357,536), c(20000,10000,0), y)
  mortality <- function(y) fit(c(9,82,155,229,302), (4:0)/10, y)
  ssb <- tonnes(by)
  F <- mortality(fy)

  # Figure 48 and the shorter advisory report assign *different* units
  # to the same trace. Use neither label. Read units and the numeric scale
  # from Fig. 51, where BOTH axes are specified by the caption. Identify
  # four isolated peaks by year colour, matching same-year Fig. 43 SSB,
  # and their order in Fig. 48. Transfer the Fig. 51 scale to the Fig. 48
  # distances above the zero line. This is a plotted-coordinate calibration,
  # independent of the printed units on the year-series axis.
  sx <- function(t) fit(c(5000,10000,15000), c(363.5,653.5,941.5), t)
  sy <- function(k) fit((5:0)*1e4, c(16.5,109.5,202.5,296.5,389.5,481.5), k)
  thousands <- function(y) fit(c(16.5,109.5,202.5,296.5,389.5,481.5), (5:0)*1e4, y)
  peak <- match(c(1998,2005,2015,2016), years)
  anchor <- cbind(x = c(239,364,561.5,555), y = c(356,252,32,171))
  stopifnot(max(abs(sx(ssb[peak]) - anchor[,1])) < 8,
            all(scatter[,,3][cbind(round(anchor[,2]), round(anchor[,1]))] %in% 180:240))
  per_pixel <- thousands(anchor[,2]) / (527 - ry[peak])
  stopifnot(all(per_pixel > 220 & per_pixel < 232))
  recruits <- function(y) (527 - y) * stats::median(per_pixel)
  rec <- recruits(ry)

  # Verify alignment against the separately drawn scatter. Use the filled
  # coloured point cores only, excluding the thin fitted stock-recruit line,
  # axes and legend. Overlapping symbols are not unique year identifiers.
  dots <- which(scatter[,,1] < 100 & scatter[,,2] > 1.95 * scatter[,,1] &
                  scatter[,,3] > 1.3 * scatter[,,2] & scatter[,,3] < 1.7 * scatter[,,2] &
                  base::row(scatter[,,1]) < 480 & col(scatter[,,1]) < 1140, arr.ind = TRUE)
  distance <- sqrt(outer(sx(ssb[1:86]), dots[,2], "-")^2 + outer(sy(rec), dots[,1], "-")^2)
  stopifnot(all(apply(distance, 1, min) < 7))

  # Read extremities of the shaded band at the marker columns. The thick
  # marker, adjacent steep slopes or a raster edge can obscure a limit.
  # Drop such limits. Do not infer limits for recruitment from a plot
  # with conflicting units. For smooth areas require neighbouring visible
  # edges to agree to within three pixels.
  limits <- function(mask, x, y, radius, transform) {
    t(vapply(seq_along(x), function(i) {
      strip <- mask[, round(x[i]) + (-1:1), drop = FALSE]
      edge <- vapply(seq_len(3), function(j) {
        yy <- which(strip[,j])
        if (!length(yy)) return(c(NA_real_,NA_real_))
        rev(range(yy)) + c(.5,-.5)
      }, numeric(2))
      out <- apply(edge, 1, function(e) {
        e <- e[is.finite(e)]
        if (length(e) < 2 || diff(range(e)) > 3 ||
            min(abs(e - y[i])) <= radius) return(NA_real_)
        transform(stats::median(e))
      })
      if (any(!is.finite(out))) out[] <- NA_real_
      out
    }, numeric(2)))
  }
  bi <- limits(b == 74, xb, by, 4, tonnes)
  fi <- limits(f > 170 & f < 228 & base::row(f) < 308, xf, fy, 2, mortality)
  stopifnot(abs(ssb[87] - 17000) < 60, abs(F[86] - .022) < .002,
            years[which.max(F)] == 1948, years[which.max(rec)] == 2015)
  # The plotted 2024 SSB (~17,000 t) differs from Table 4 by ~330 t.
  # Only the exact table boundary is retained in the earlier import. For
  # 2023 F, retain only the exact Table 4 result below.
  series <- function(type, measure, sex, age, years, x, ci, unit, ref, note, digits) {
    j <- seq_along(years)
    row(type = type, measure = measure, sex = sex, age = age, year = years,
        scenario = "ensemble", value = round(x[j], digits),
        lwr = round(ci[j,1], digits), upr = round(ci[j,2], digits), unit = unit,
        source_type = "digitized", source_reference = paste(url, ref),
        notes = paste(ifelse(is.na(ci[j,1]), "Digitized fields: value.",
                             "Digitized fields: value, lwr, upr. Limits are 95% credible intervals."),
                      "Full ensemble posterior median.", note))
  }
  biomass <- series("biomass", "SSB", "female", NA_integer_, years, ssb, bi, "t",
                    "Fig. 43, p. 46, female spawning biomass",
                    "January female SSB. One pixel spans about 56 t. Separate from the gftrends draw subset.", -2)
  recruitment <- series("recruitment", "recruitment", "combined", 0L, years,
                  rec, matrix(NA_real_,86,2), "thousand fish",
                  "Fig. 48, p. 48, age-0 series calibrated against Fig. 51, p. 50, recruitment vs SSB",
                  paste("Both sexes, calendar year of age-0 entry. Fig. 51 sets the scale.",
                        "Fig. 48 and advisory units conflict. About 225 thousand fish per pixel.",
                        "Limits omitted because their scale cannot be checked separately."), -2)
  fishing <- series("mortality", "fishing_mortality_summary", NA_character_, NA_integer_,
                    years[-86], F, fi, "per year", "Fig. 50, p. 49, annual fishing mortality",
                    "Source scalar F. Age weighting unspecified. One pixel spans about 0.0014 per year.", 3)
  rbind(biomass, recruitment, fishing, bc_petrale_tables(report, row, url))
}

# Printed Tables 4 and 5 have 17 fitted parameters followed by 13 management
# quantities. Keep components in separate scenarios. Existing published
# ensemble B2024, BMSY and FMSY are not added a second time.
bc_petrale_tables <- function(report, row, url) {
  text <- pdftools::pdf_text(report)
  stopifnot(length(text) == 186, grepl("Table 4. Estimated", text[46], fixed = TRUE),
            grepl("Table 5. Estimated", text[47], fixed = TRUE))
  read_table <- function(page, n) {
    lines <- trimws(strsplit(gsub(",", "", page), "\n", fixed = TRUE)[[1]])
    nums <- lapply(strsplit(lines, "[[:space:]]+"), function(v) {
      x <- suppressWarnings(as.numeric(tail(v, n)))
      if (length(x) == n && all(is.finite(x))) x
    })
    z <- do.call(rbind, nums)
    stopifnot(nrow(z) == 30, ncol(z) == n)
    z
  }
  a <- read_table(text[46], 3)
  b <- read_table(text[47], 9)
  stopifnot(all(a[18,] == c(10830,17330,27977)), a[30,2] == 1352,
            all(b[18,c(2,5,8)] == c(17193,13596,21096)))
  param <- c("Ln(R0)", "Steepness", "Extra SD for QCS Index", "Extra SD for HS Index",
             "Extra SD for WCVI Index", "Fishery selectivity peak (beginning age for the plateau)",
             "fishery ascending width", "fishery male offset", "QCS peak", "QCS ascending width",
             "QCS male offset", "HS peak", "HS ascending width", "HS male offset",
             "WCVI peak", "WCVI ascending width", "WCVI male offset")
  # Exclude ratios to the two scaled reference points for which there is
  # no separate standard measure. B0 is an equilibrium reference only.
  names <- c(param, "SSB", "Bmsy", "SSB_ratio_to_SSBMSY", "LRP", NA, "USR", NA,
             "unfished_spawning_biomass", "SSB_ratio_to_B0", "fishing_mortality_summary",
             "Fmsy", "F_ratio_to_Fmsy", "msy")
  types <- c(rep("parameter", 17), rep("biomass", 9), rep("mortality", 3), "management")
  units <- c("log(thousand fish)", "proportion", rep("log SD",3),
             rep(c("years", "native parameter", "native parameter"), 4),
             "t","t","ratio","t","ratio","t","ratio","t","ratio","per year","per year","ratio","t")
  year <- c(rep(NA_integer_,17),rep(2024L,7),NA_integer_,2024L,2023L,2024L,2023L,2024L)
  detail <- c("Log unfished recruitment.", "Beverton-Holt steepness.",
              rep("Extra survey standard deviation.",3),
              rep(c("Age at the beginning of the selectivity plateau.",
                    "Ascending width on the reported parameter scale.",
                    "Male offset on the reported parameter scale."),4),
              "Female biomass in January 2024.", "Female spawning biomass at MSY.",
              "January 2024 female spawning biomass relative to BMSY.",
              "0.4 BMSY.", "", "0.8 BMSY.", "", "Unfished equilibrium female spawning biomass.",
              "January 2024 female spawning biomass relative to B0.",
              "Source annual scalar F. Age weighting unspecified.", "Fishing mortality at MSY.",
              "Annual scalar F relative to FMSY.", "Maximum sustainable yield.")
  portions <- list(ensemble = a, baseM = b[,1:3], lowM = b[,4:6], highM = b[,7:9])
  do.call(rbind, lapply(names(portions), function(s) {
    idx <- which(!is.na(names))
    if (s == "ensemble") idx <- setdiff(idx, c(18,19,28))
    z <- portions[[s]][idx,,drop = FALSE]
    ref <- if (s == "ensemble") "Table 4, p. 40" else "Table 5, p. 41"
    row(type = types[idx], measure = names[idx], sex = ifelse(idx %in% 18:26, "female", NA),
        year = year[idx], scenario = s, value = z[,2], lwr = z[,1], upr = z[,3],
        unit = units[idx], source_type = "official_table", source_reference = paste(url, ref),
        notes = paste(if (s == "ensemble") "Full ensemble" else paste(s, "component"),
                      "posterior median and equal-tail 95% credible limits.", detail[idx]))
  }))
}

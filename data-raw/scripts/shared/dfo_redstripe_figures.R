# Starr and Haigh (2021), Appendix F. Zero-based positions in the original
# indexed PDF rasters. Run 16 only, with a separate calibration for each sex.
redstripe_ages <- function(north, raster, input) {
  panel <- function(series, years, page, figure, offsets, bytes, grey,
                    cols, width, height, bottom, top, tick, pixels) {
    commercial <- series == "Combined fishery"
    sexes <- c("female", "male")
    do.call(rbind, lapply(1:2, function(s) {
      img <- raster(offsets[s], bytes[s], width, height)
      # x ticks at 0, 10, ..., 40. Use each panel's 0 tick and 10-age spacing.
      x0 <- switch(as.character(cols),
        "1" = 299.5, "4" = c(279.5, 979.5, 1680.5, 2380.5),
        "5" = if (figure == 73) c(274.5, 834.5, 1394.5, 1955.5, 2515.5) else
          c(273.5, 824.5, 1374.5, 1925.5, 2475.5))
      dx <- if (cols == 1) 27 else if (cols == 4) 15.75 else if (figure == 73) 12.6 else 12.385
      do.call(rbind, lapply(seq_along(years), function(j) {
        row <- (j - 1L) %/% cols + 1L
        col <- (j - 1L) %% cols + 1L
        y <- (top[row] + 4L):floor(bottom[row] - 2)
        # The observed dots have RGB (51,51,51) on white, (38,38,38)
        # on grid lines, and (51,0,0) or (6,29,51) atop red or blue curves.
        # Prediction lines alone never have those colours. Omit obscured dots
        # and marks within two pixels of the frame, without inferring zeros.
        values <- vapply(1:40, function(a) {
          x <- round(x0[col] + a * dx)
          zone <- img[y + 1L, x + 1L + (-3:3)]
          palette <- switch(as.character(grey[s]),
                            "25" = if (s == 1) c(25, 24, 16) else c(25, 14, 16),
                            "28" = c(28, 16, 19), "22" = c(22, 21, 13),
                            "23" = c(23, 22, 14), "26" = c(26, 15, 17),
                            "27" = c(27, 15, 18))
          dot <- y[rowSums(matrix(zone %in% as.raw(palette), nrow(zone))) >= 2L]
          if (length(dot) < 6 || diff(range(dot)) > 13) return(NA_real_)
          centre <- mean(range(dot))
          if (max(dot) > bottom[row] - 3) centre <- min(dot) + 6
          if (centre >= bottom[row] - 2) return(NA_real_)
          round((bottom[row] - centre) * tick[s] / pixels[s], 4)
        }, numeric(1))
        keep <- which(is.finite(values))
        offset <- as.integer(commercial && s == 2)
        input(if (commercial) "catch" else "index", "proportion_at_age",
              "proportion_numbers", values[keep], "proportion",
              sprintf("p. %d, Fig. F.%d, %s %d %s observed dots", page + offset,
                      figure + offset, series, years[j], sexes[s]),
              year = years[j], age = keep, sex = sexes[s],
              fleet = if (commercial) series else "",
              survey = if (commercial) "" else series, sampling_time = 0.5,
              observation_id = paste(series, years[j]), source_type = "digitized",
              transformation = "Native image, linear age and proportion ticks. Read grey dot centres.",
              notes = paste("Joint sex and age proportions. Age 40 is 40+.",
                            "Partial panel. Indistinct marks omitted. No renormalization."))
      }))
    }))
  }
  if (north) {
    rbind(
      panel("Combined fishery", c(1998:1999, 2001:2003, 2005:2011), 193, 6,
            c(33181807, 33087507), c(94274, 93879), c(25, 28), 5, 3200, 3200,
            c(1161.5, 2036.5, 2912.5), c(350, 1226, 2101), c(.05, .05), c(217.9, 259.7)),
      panel("HS Synoptic", 2009, 198, 11, c(32827115, 32855039), c(27736, 25028),
            c(22, 25), 1, 1600, 1600, 1312.5, 301, c(.02, .05), c(184.2, 283.7)),
      panel("WCHG Synoptic", c(2008, 2010, 2012, 2016), 202, 15,
            c(32563799, 32614253), c(50266, 49905), c(23, 26), 4, 3200, 1600,
            1312.5, 350, c(.05, .05), c(244.3, 276.3))
    )
  } else {
    rbind(
      panel("Combined fishery", c(1990:1992, 1994, 1996, 1998:2016), 265, 64,
            c(28694730, 28579936), c(118768, 114370), c(25, 28), 5, 3200, 3200,
            c(811.5, 1336.5, 1861.5, 2386.5, 2912.5), c(350, 875, 1400, 1925, 2451),
            c(.05, .05), c(83, 131.7)),
      panel("GIG Historical", 1994, 270, 69, c(28303044, 28330654), c(27422, 26487),
            c(22, 25), 1, 1600, 1600, 1312.5, 301, c(.02, .02), c(228.5, 184.2)),
      panel("WCVI Synoptic", seq(2008, 2016, 2), 274, 73,
            c(28037379, 28088376), c(50809, 49078), c(25, 27), 5, 3200, 1600,
            1312.5, 350, c(.05, .05), c(149.3, 225.5)),
      panel("QCS Synoptic", c(2003:2005, seq(2007, 2015, 2)), 278, 77,
            c(27683088, 27757519), c(74243, 71150), c(25, 28), 5, 3200, 2400,
            c(1198.5, 2112.5), c(350, 1263), c(.05, .05), c(237.3, 268.8))
    )
  }
}

redstripe_trajectories <- function(north, raster, output) {
  # Upper left panel. Black base-case line only. Legend sits below every
  # base-case point. The 1940 and 2018 values are taken from Tables F.5/F.19.
  img <- if (north) raster(30391089, 130980, 3200, 3200) else raster(33785677, 156348, 3200, 3200)
  years <- 1940:2018
  x <- round(278.5 + (years - 1940) * (1548.5 - 278.5) / 80)
  y <- vapply(x, function(k) {
    yy <- 55:(if (k < 880) 940 else 1300)
    hit <- yy[img[yy + 1, k + 1] == as.raw(0)]
    if (!length(hit) || any(diff(hit) > 1)) return(NA_real_)
    mean(range(hit))
  }, numeric(1))
  ssb <- if (north) 8000 - (y - 199.5) * 6000 / 1132 else 35000 - (y - 126.5) * 25000 / 1072
  anchors <- if (north) c(7216, 6500) else c(26149, 16235)
  stopifnot(all(abs(ssb[c(1, 79)] - anchors) < if (north) 50 else 150))
  keep <- is.finite(ssb) & years > 1940 & years < 2018
  biomass <- output("biomass", "SSB", round(ssb[keep], -1), "t",
    if (north) "p. 238, Fig. F.41" else "p. 314, Fig. F.103",
    year = years[keep], sex = "female", source_type = "digitized",
    notes = "Upper left, solid black base-case line. Median beginning-year mature female biomass, rounded to 10 t.")

  # Age-1 recruitment, thousands. X ticks are five years apart. Side
  # columns cross the three horizontal lines of a box. Only retain a median
  # when the quartiles and median are separated. Whiskers mark 5% and 95%.
  img <- if (north) raster(30630100, 24830, 2500, 1600) else raster(35369861, 28549, 2500, 1600)
  years <- 1940:2017
  x <- round(317.5 + (years - 1940) * (2417.5 - 317.5) / 80)
  yy <- 50:1345
  to_fish <- function(y) {
    value <- if (north) (1321.5 - y) * 50000 / 1176 else (1331.5 - y) * 80000 / 1058
    round(value, -2)
  }
  vals <- vapply(x, function(k) {
    lines <- yy[img[yy + 1, k + 1 + 4] == as.raw(0)]
    bins <- split(lines, cumsum(c(TRUE, diff(lines) > 1)))
    middle <- if (length(bins) == 3) mean(bins[[2]]) else NA_real_
    bar <- yy[rowSums(img[yy + 1, k + 1 + (-1:1)] == as.raw(0)) > 0]
    to_fish(c(middle, max(bar) - 1.5, min(bar) + 1.5))
  }, numeric(3))
  keep <- which(is.finite(vals[1, ]))
  recruits <- output("recruitment", "recruitment", vals[1, keep], "thousand fish",
    if (north) "p. 226, Fig. F.37" else "p. 302, Fig. F.99",
    year = years[keep], age = 1, lwr = vals[2, keep], upr = vals[3, keep],
    source_type = "digitized", notes = paste(
      "Upper boxplot. Both sexes, posterior median with 5th and 95th percentiles.",
      "Rounded to 100 thousand fish. Omitted unresolved boxes."))
  rbind(biomass, recruits)
}

# DFO Research Document 2016/009. Byte positions refer to the original
# FlateDecode streams of the checked English PDF (zero-based offsets).
rock_sole_ages <- function(ab, stream, input) {
  # These RGB images are stored upside down. Positions refer to the original
  # image, before display rotation. Use black observed dots, excluding red
  # predictions, gray guides and any mark clipped by the zero line.
  read_panel <- function(page, figure, name, years, offset, size, width, height,
                         left, span, zero, top, pixels, edge) {
    rgb <- array(as.integer(stream(offset, size)), c(3, width, height))
    black <- t(rgb[1,,] < 80 & rgb[2,,] < 80 & rgb[3,,] < 80)
    fishery <- name == "Trawl"
    do.call(rbind, lapply(seq_along(years), function(j) {
      y0 <- zero[(j - 1L) %/% 4L + 1L]
      x0 <- left + ((j - 1L) %% 4L) * span
      x <- x0 + (1:12 - 0.25) * span / 12.5
      y <- (floor(y0) + edge):(floor(y0) + top)
      obs <- vapply(x, function(k) {
        dot <- y[rowSums(black[y + 1L, round(k) + 1L + (-2:2)]) >= 2L]
        if (length(dot) < 2L || diff(range(dot)) > 10L || min(dot) <= min(y))
          return(NA_real_)
        round((mean(range(dot)) - y0) / pixels, 3)
      }, numeric(1))
      keep <- which(is.finite(obs))
      input(if (fishery) "catch" else "index", "proportion_at_age",
            "proportion_numbers", obs[keep], "proportion",
            sprintf("p. %d, Fig. F.%d, %s %d observed dots", page, figure, name, years[j]),
            year = years[j], age = keep, sex = "female", sampling_time = 0.5,
            fleet = if (fishery) name else "", survey = if (fishery) "" else name,
            source_type = "digitized", observation_id = paste(name, years[j]),
            transformation = "Black dot centres on linear age and proportion axes, rounded to 0.001.",
            notes = "Weighted proportions, age 12 is 12+. Unresolved dots omitted. No renormalization.")
    }))
  }
  # Age ticks have one class per 1/12.5 panel width. The vertical scale
  # is measured in pixels per unit proportion between labelled axis ticks.
  if (ab) {
    rbind(
      read_panel(186, 3, "Trawl", c(1992, 1993, 2001:2007, 2010), 11275134, 60979,
                 702, 962, 64, 144.75, c(613, 342, 71), 252, 532, 2),
      read_panel(187, 4, "QCS Synoptic", c(2003:2005, 2007, 2009, 2011),
                 11337132, 57382, 882, 842, 101.5, 184.25, c(432.5, 123.5), 281, 735, 3)
    )
  } else {
    rbind(
      read_panel(214, 24, "Trawl", c(1978, 1979, 1988, 1990:2007, 2009, 2010),
                 12786344, 81887, 710, 964, 74, 143.75,
                 c(753, 619, 485, 350, 216, 82), 115, 320, 2),
      read_panel(215, 25, "HS Assemblage", c(1996, 1998, 2000, 2002, 2003),
                 12869268, 62331, 936, 924, 96.5, 202, c(470.5, 132.5), 308, 1029, 3),
      read_panel(216, 26, "HS Synoptic", c(2005, 2007, 2009, 2011),
                 12932629, 79650, 1408, 868, 143.5, 302, 181.5, 467, 1633, 4)
    )
  }
}

rock_sole_history <- function(ab, stream, output) {
  # Read vertical whiskers and horizontal median segments from vector boxplots.
  # Every panel starts in 1945. Validate equal annual spacing against the ticks.
  vectors <- function(offset, n) {
    raw <- stream(offset, n)
    raw[raw == as.raw(0)] <- as.raw(32)
    trimws(strsplit(rawToChar(raw), "\n", fixed = TRUE)[[1]])
  }
  boxes <- function(path, first, middle, spacing, low_origin, median_origin, scale) {
    coordinates <- function(start) {
      lines <- strsplit(path[start + 0:137], " ", fixed = TRUE)
      stopifnot(all(vapply(lines, `[`, "", 3L) == rep(c("m", "l"), 69)))
      xy <- matrix(as.numeric(unlist(lapply(lines, `[`, 1:2))), ncol = 2, byrow = TRUE)
      stopifnot(all(abs(diff(xy[seq(1L, 138L, 2L), 1]) - spacing) < .2))
      matrix(xy[, 2], ncol = 2, byrow = TRUE)
    }
    bounds <- coordinates(first)
    point <- coordinates(middle)
    stopifnot(all(point[, 1] == point[, 2]))
    out <- cbind(bounds[, 1] + low_origin, point[, 1] + median_origin,
                 bounds[, 2] + low_origin) * scale
    stopifnot(all(out[, 1] <= out[, 2]), all(out[, 2] <= out[, 3]))
    out
  }
  # F.21/F.46, upper left: the historical (black) boxes end immediately
  # before the red forecasts. Correct panel translations relative to y=0.
  p <- if (ab) vectors(12708067, 32019) else vectors(14682419, 25906)
  red <- which(p == "1 0 0  SCN")[1]
  ssb <- if (ab) {
    boxes(p, 143, red - 139, 473.85 / 20,
          (6454.9855 - 5674.2709) / .999942,
          (5936.9857 - 5674.2709) / .999942, 10000 / 1166.89)
  } else {
    boxes(p, 139, red - 139, 473.85 / 20,
          (6204.5400 - 5674.2709) / .999942,
          (6204.5400 - 5674.2709) / .999942 + 63.6899, 30000 / 1000.37)
  }
  # F.18/F.43, F.19/F.44. Origins and tick differences are in PDF path
  # units. There are 69 annual boxes per panel, spaced 389.04 per decade.
  p <- if (ab) vectors(12690943, 10556) else vectors(14665260, 10648)
  origin <- if (ab) 5555.52 - 5448.72 else 5547.04 - 5476.72
  rec <- boxes(p, 121, 604, 38.904, origin, origin,
               if (ab) 14000 / 1708 else 140000 / 1698.08)
  u <- if (ab) boxes(p, 1064, 1537, 38.904, 7.52, 7.52, .5 / 1637.76) else
    boxes(p, 1094, 1577, 38.904, 21.68, 21.68, .4 / 1612.24)
  stopifnot(abs(ssb[1, 2] - if (ab) 7479 else 19329) < 10,
            abs(u[69, 2] - if (ab) .11 else .039) < .001)
  annual <- function(x, keep, kind, measure, unit, ref, digits, note, age = NA_integer_) {
    v <- round(x[keep, ], digits)
    output(kind, measure, v[, 2], unit, ref, year = (1945:2013)[keep], age = age,
           lwr = v[, 1], upr = v[, 3], source_type = "digitized",
           notes = paste("Posterior median and central 95% credible interval.", note))
  }
  rbind(
    annual(ssb, 2:69, "biomass", "SSB", "t",
           if (ab) "p. 202, Fig. F.21, top left" else "p. 234, Fig. F.46, top left",
           -1, "Historical start-year mature females rounded to 10 t."),
    annual(rec, 1:69, "recruitment", "recruitment", "thousand fish",
           if (ab) "p. 200, Fig. F.18, upper panel" else "p. 232, Fig. F.43, upper panel",
           -1, "Age class 1, rounded to 10 thousand females.", age = 1),
    annual(u, 1:68, "mortality", "harvest_rate", "proportion",
           if (ab) "p. 200, Fig. F.19, lower panel" else "p. 232, Fig. F.44, lower panel",
           5, "Catch divided by midyear vulnerable biomass. Rounded to 0.00001.")
  )
}

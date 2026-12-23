# DFO Research Document 2022/010. Read the embedded images at their native
# resolution. Palette indices, stream offsets and tick locations are specific
# to this report. Coordinates below are zero based.
yellowmouth_figures <- function() {
  source("data-raw/scripts/shared/pacific_figure.R", local = TRUE)
  id <- "dfo_yellowmouth_2021"
  report <- "https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41091449.pdf"
  pdf <- "source_cache/dfo_yellowmouth/source_material/dfo_yellowmouth_2021_assessment_2022_010.pdf"
  sha <- "58b54e8977132d24c7d6455b29a16320923e01201dbff853edc678f7df525e4c"
  raster <- function(...) pacific_pdf_raster(pdf, sha, ...)
  bands <- function(mask) {
    i <- which(mask) - 1L
    split(i, cumsum(c(TRUE, diff(i) > 1)))
  }

  # Figures F.3–F.11. The x ticks run from 0 to 60 in tens. The y ticks
  # are 0.05 apart, mirrored about the shared baseline. Count only observed
  # orange/green fills and their edges. Exclude the darker predicted curves.
  panels <- function(fig, img, years, survey, colours, xticks, zero, pixels, cols) {
    years <- as.integer(years)
    catch <- fig == 3
    out <- lapply(seq_along(years), function(k) {
      row <- (k - 1) %/% cols + 1L
      col <- (k - 1) %% cols + 1L
      centres <- round(seq(xticks[col, 1], xticks[col, 2], length.out = 61)[-1])
      y <- zero[row]
      z <- lapply(1:2, function(s) {
        side <- if (s == 1L) -1 else 1
        distance <- seq(0.5, floor(min(diff(zero)) * 0.47), 1)
        strip <- img[1 + y + side * distance, ]
        vapply(centres, function(x) {
          bar <- strip[, 1 + x + (-2:2)]
          observed <- bar == colours[s] | bar == colours[s+2L]
          if (!any(observed)) return(NA_real_)
          height <- max(distance[rowSums(observed) > 0])
          # A single coloured row next to the grey zero line can be just the bar outline.
          if (height < 2) return(NA_real_)
          # Male bars touching the lower frame cannot be distinguished from clipped bars.
          if (s == 2L && fig %in% c(5,9,11) && height >= (if (cols == 2L) 588 else 400)) return(NA_real_)
          height / pixels
        }, numeric(1))
      })
      value <- round(unlist(z), 4)
      sex <- rep(c("female", "male"), each = 60)
      age <- rep(1:60, 2)
      total <- sum(value, na.rm = TRUE)
      name <- if (catch) "Trawl+" else survey
      result <- pacific_database_row("inputs", assessment_id = id,
        type = if (catch) "catch" else "index", measure = "proportion_at_age",
        basis = "proportion_numbers", fleet = if (catch) name else "",
        survey = survey, sex = sex, region = if (catch) "PMFC 3CD+5ABCDE" else "BC coast",
        year = years[k], year_basis = "calendar_year", age = age, value = value,
        observation_id = paste(name, years[k]), unit = "proportion",
        sampling_time = 0.5, source_type = "digitized",
        source_reference = paste0(report, " Figure F.", fig, ", p. ", 191 + fig,
          ", ", years[k], " panel, observed bars. Table E.1."),
        notes = sprintf(paste("Run 75 joint female and male number proportions, age 60+.",
          "Incomplete panel. One pixel is %.5f. Bars under two pixels and unreadable cells omitted.",
          "Panel sum %.4f without rescaling. Fitted curves excluded."), 1 / pixels, total))
      result[is.finite(value), ]
    })
    do.call(rbind, out)
  }
  x3 <- cbind(c(274.5,1051.5,1828.5), c(933.5,1709.5,2486.5))
  x2 <- cbind(c(356.5,1486.5), c(1314.5,2444.5))
  x5 <- cbind(258.5,721.5)[rep(1,5), ] + (0:4)*546
  inputs <- rbind(
    panels(3, raster(17558347,144843,3000,3200),
      c(1979:1980,1990:1996,1998:2003,2005,2007,2009:2019), "",
      c(81,23,79,22), x5, c(313.5,813.5,1312.5,1811.5,2310.5,2809.5), 989, 5),
    panels(5, raster(17804796,82059,2600,2800), seq(2003,2019,2),
      "Queen Charlotte Sound synoptic trawl survey", c(76,21,74,20), x3,
      c(509.5,1374.5,2239.5), 1930, 3),
    panels(7, raster(17979304,64511,2600,2800), c(1996,2006,2010,2012),
      "West Coast Vancouver Island synoptic trawl survey", c(81,23,79,22), x2,
      c(739.5,2010.5), 2640, 2),
    panels(9, raster(18127229,83876,2600,2800), c(1997,2006:2008,2010,2012,2014,2016,2018),
      "West Coast Haida Gwaii synoptic trawl survey", c(77,21,75,20), x3,
      c(509.5,1374.5,2239.5), 2274, 3),
    panels(11, raster(18300639,58759,2600,2800), c(1979,1994,1995),
      "Goose Island Gully historical trawl survey", c(80,23,78,22), x2,
      c(739.5,2010.5), 2427, 2)
  )

  # Figures F.27 and F.30. Tick centres for 1940, 1960, ..., 2020.
  years <- 1935:2022
  ticks <- c(537.5,1079.5,1622.5,2165.5,2708.5)
  x <- round(predict(lm(ticks ~ year, data.frame(year = seq(1940,2020,20))),
                     data.frame(year = years)))
  make_output <- function(ssb, values) {
    point <- values[2, ]
    mixed <- ssb & years == 1935
    point[mixed] <- 26385
    ref <- if (ssb) "Figure F.27, p. 225" else "Figure F.30, upper panel, p. 228 and Figure 4, p. 17"
    rows <- pacific_database_row("outputs", assessment_id = id,
      type = if (ssb) "biomass" else "recruitment",
      measure = if (ssb) "SSB" else "recruitment",
      sex = if (ssb) "female" else "combined", region = "BC coast",
      year = years, age = if (ssb) NA_integer_ else 0L,
      value = point, lwr = values[1, ], upr = values[3, ],
      unit = if (ssb) "t" else "thousand fish",
      source_type = ifelse(mixed, "official_document", "digitized"),
      source_reference = paste0(report, " ", ref, ifelse(mixed, " and Appendix F.2.3 (median)", "")),
      notes = paste(ifelse(mixed,"Digitized fields: lwr, upr.","Digitized fields: value, lwr, upr."),
        "Composite base case. Start of year posterior median and central 90% credible limits.",
        if (ssb) "One pixel is 37 tonnes." else "Age-0 fish of both sexes. One pixel is 57 thousand fish."))
    rows[!is.na(point) & !(ssb & years == 2022), ]
  }
  b <- raster(20092846,62855)
  B <- vapply(x, function(col) {
    # The two filled edges define the 90% envelope even between dashes.
    # Identify the thick central curve separately from the dotted quartiles.
    line <- b[, 1 + max(404, min(2753, col))]
    edges <- range(which(line == 3 | line == 75) - 1L)
    bars <- Filter(function(v) length(v) >= 10L && min(abs(mean(v)-edges)) > 30, bands(line == 3))
    stopifnot(length(bars) == 1L)
    round((2047.5 - c(edges[2],mean(bars[[1]]),edges[1])) * 70000 / 1886, -2)
  }, numeric(3))
  r <- raster(20378855,48914)
  R <- vapply(x, function(col) {
    line <- rowSums(r[,1 + col + (-2:2)] == 0) >= 3
    line[c(1:120,2119:2400)] <- FALSE
    ink <- which(line) - 1L
    bars <- bands(line)
    if (length(bars) != 3L) return(rep(NA_real_,3))
    # Whiskers have a 4-pixel stroke.
    round((2047.5 - c(max(ink)-1.5, mean(bars[[2]]), min(ink)+1.5)) * 100000 / 1748, -2)
  }, numeric(3))
  stopifnot(abs(B[2,1] - 26385) <= 150, abs(B[2,88] - 18001) <= 250,
            identical(years[is.na(R[2,])], c(1992:1995,1998L)))
  list(inputs = inputs, outputs = rbind(make_output(TRUE,B), make_output(FALSE,R)))
}

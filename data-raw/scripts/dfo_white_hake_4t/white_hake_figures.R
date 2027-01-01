source("data-raw/scripts/shared/assessment_rasters.R")

white_hake_figures <- function(path) {
  white <- figure_file(path, "67f49f22f7b0c77e3b878d42ec158ef552c98528f1c9027071b57ba238ef723c")
  # Fig. 4.5, x ticks at 1980 and 2020, 0 and 100 kt.
  x <- 357 + (1978:2022 - 1980) * (1560.5 - 357) / 40
  ss <- read_band(white(3630324, 127155, 1800, 1119), x, 918, 7.49, 73:932, 130, 236)
  # Fig. 4.7 upper panel. Use the plotted year. The period means check the year assignments.
  x <- 253 + (1978:2022 - 1980) * (1356 - 253) / 40
  r <- read_band(white(3796119, 49622, 1500, 1800, c(3795812, 121)),
                 x, 726, 573 / 150, 65:715, 135, 230)

  # Fig. 4.6. In the red channel the black M line is dark, the red F line
  # is white. Exclude the legend and the dashed zero line from the search.
  m <- white(3760687, 32735, 1200, 1500, c(3760349, 152))
  m[41:74, 170:355] <- 255
  m[540:716, 170:507] <- 255
  x <- 234 + (1978:2022 - 1980) * 19.1
  # Shading stops one pixel before the outside of the stroke.
  x[c(1, 45)] <- c(197, 1035)
  m1 <- read_band(m, x, 421, 383/1.5, 30:401, 150, 240)
  m2 <- read_band(m, x, 917, 128, 525:906, 150, 240)
  # Early red and black strokes meet. Omit 1980 and 1981 and read the
  # remaining medians only where there is a distinct black stroke.
  j <- which(!1978:2022 %in% 1980:1981)
  m3 <- vapply(x[j], function(col) {
    rows <- 1098:1403
    dark <- rows[m[rows + 1, round(col) + 1] < 150]
    stopifnot(length(dark) >= 4, diff(range(dark)) <= 10)
    (1413 - mean(range(dark))) / 128
  }, numeric(1))
  # Text checks on pp. 31–33. Never replace printed estimates.
  stopifnot(max(abs(ss$value[c(1, 3, 23, 37, 45)] - c(45, 66, 6, 4.2, 6.1))) < 0.25,
    abs(mean(r$value[1:20]) - 49.11) < 0.12, abs(mean(r$value[21:45]) - 56.6) < 0.12,
    max(abs(m1$value[c(1, 45)] - c(0.5, 1.1))) < 0.03,
    max(abs(m2$value[c(1, 27, 45)] - c(0.36, 2.3, 1.68))) < 0.03,
    max(abs(m3[c(1, 26, 43)] - c(0.31, 1.62, 1.05))) < 0.01)
  id <- "dfo_white_hake_4t_2024"
  years <- 1978:2022
  band <- "Median and outer 95% interval from MCMC samples."
  mortality <- function(group, data, ix) {
    figure_rows(id, "mortality", "natural_mortality_at_age", years[ix],
      round(data, 2), "per year",
      paste("DFO Research Document 2025/008, p. 32, Figure 4.6, ages", group),
      paste("Black M line read to about 0.01 per year.",
        if (is.numeric(data)) "Median only. F overlaps the band." else band),
      age_group = group)
  }
  k <- -c(23, 37, 45)
  rbind(
    figure_rows(id, "biomass", "SSB", years[k], round(ss[k, ], 1), "kt",
      "DFO Research Document 2025/008, p. 31, Figure 4.5",
      paste(band, "Reading precision about 0.2 kt.")),
    figure_rows(id, "recruitment", "recruitment", years, round(r, 1), "million fish",
      "DFO Research Document 2025/008, p. 33, Figure 4.7 upper panel",
      paste(band, "Age-2 abundance by plotted year. Reading precision about 0.5 million."),
      age = 2),
    mortality("2-3", m1[2:44, ], 2:44),
    mortality("4-5", m2[-c(1, 27, 45), ], -c(1, 27, 45)),
    mortality("6+", m3[-c(1, 26, 43)], j[-c(1, 26, 43)])
  )
}

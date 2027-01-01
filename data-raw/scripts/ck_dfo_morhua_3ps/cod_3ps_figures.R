source("data-raw/scripts/shared/assessment_rasters.R")

cod_3ps_figures <- function(path) {
  cod <- figure_file(path, "759b26fe500dca205b669cf9475707d0b67604ca3c0cf00fb98aae0328d23728")
  # Figs. 56 and 58. The panels end in different years. Grid positions
  # mark 1960 and 2020. A dotted horizontal line crosses each series.
  ssb <- cod(15005318, 32206)
  recruits <- cod(15070969, 36540)
  trace <- function(img, x, zero, step, ref) {
    vapply(x, function(col) {
      cut <- img[, min(779, max(113, round(col))) + 1]
      points <- which(cut < 114) - 1
      points <- points[points > 17 & points < 377]
      if (ref == 302 && col > 754) points <- points[points > 315]  # label '74'
      if (any(abs(points - ref) > 4)) points <- points[abs(points - ref) > 2]
      stopifnot(length(points) > 0, diff(range(points)) < 28)
      (zero - mean(range(points)))/step
    }, numeric(1))
  }
  c1 <- trace(ssb, 122.5 + (1959:2025 - 1960)*606.5/60, 386.5, 190/200, 324)
  c2 <- trace(recruits, 122.5 + (1959:2024 - 1960)*616/60, 373, 287.5/300, 302)
  # Check five historical overlaps, the separate projection, and Fig. 58's mean.
  stopifnot(max(abs(tail(c1, 6) - c(27.6, 26.7, 27.4, 27.7, 29.9, 33.2))) < 1,
    max(abs(tail(c2, 5) - c(17.4, 20, 34.3, 36.8, 36.6))) < 1,
    abs(mean(c2) - 74) < 0.25, which.max(c2) == 7L)
  id <- "dfo_cod_3ps_2024"
  rbind(
    figure_rows(id, "biomass", "SSB", 1959:2019, round(c1[1:61]), "kt",
      "DFO Research Document 2026/051, p. 82, Figure 56",
      "HYBRID median read from the black curve to about 1 kt. Limits not digitized."),
    figure_rows(id, "population", "recruitment", 1959:2019, round(c2[1:61]), "million fish",
      "DFO Research Document 2026/051, p. 83, Figure 58",
      "Age-2 recruitment read from the solid line to about one million fish. Limits not digitized.",
      age = 2)
  )
}

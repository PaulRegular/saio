# DFO Research Document 2023/070, Figure F.26 (upper panel, printed p. 244).
bc_canary_recruitment <- function(
    pdf = "source_cache/dfo_canary_bc/supporting_sources/research_2023_070.pdf") {
  sha <- "7cced8b771f26287d201f54acf3f144880186d07df039da69e871b5dfe2fb0b9"
  # PDF page 250, image object 1159. Index 0 is black in this palette.
  panel <- pacific_pdf_raster(pdf, sha, offset = 25351576, bytes = 48374)
  years <- 1935:2022
  # The x ticks at 1940 and 2020 are centred at columns 536.5 and 2686.5.
  centres <- round(536.5 + (years - 1940) * (2686.5 - 536.5) / 80)
  rows <- 130:2100  # exclude the frame and axis labels
  pixels <- vapply(centres, function(x) {
    # A central strip crosses the two whiskers and the median. Each
    # four-pixel stroke extends 1.5 pixels beyond its centre line.
    ink <- rows[rowSums(panel[rows, x + (-2:2)] == as.raw(0)) > 0]
    bands <- split(ink, cumsum(c(TRUE, diff(ink) > 1)))
    stopifnot(length(bands) == 3L, length(bands[[2]]) == 4L)
    c(lwr = max(ink) - 1.5, value = mean(bands[[2]]), upr = min(ink) + 1.5)
  }, numeric(3))
  # The y ticks at 0, 5000, 10000, 15000 are 619 pixels apart.
  recruits <- round((2048.5 - pixels) * 5000 / 619, -1)
  pacific_database_row("outputs", assessment_id = "dfo_canary_bc_2022",
    type = "recruitment", measure = "recruitment", year = years, age = 0L,
    sex = "combined", region = "BC coast", unit = "thousand fish",
    value = recruits["value", ], lwr = recruits["lwr", ], upr = recruits["upr", ],
    source_type = "digitized",
    source_reference = paste("https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41218875.pdf",
      "DFO 2023/070, Figure F.26, upper panel, p. 244 (PDF p. 250). Quantiles in Figure 5, p. 20."),
    notes = paste("Digitized fields: value, lwr, upr. Run24 age-0 recruits of both sexes.",
      "Posterior median and equal-tail 90% credible limits (5%, 95%) from boxplot pixels,",
      "rounded to the nearest 10 thousand fish. Forecasts excluded."))
}

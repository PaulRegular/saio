source("data-raw/scripts/shared/pacific_figure.R", local = TRUE)
source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)

# Upper coastwide panels only. The offsets address PDF objects 999 and 1005
# in the validated 310-page Waves copy of Research Document 2025/004.
bc_pop_historical_outputs <- function(cache = "source_cache/dfo_pop_bc/dfo_pop_bc_2023") {
  pdf <- file.path(cache, "assessment_2023_waves.pdf")
  sha <- "aabd6ad4f3678b8fb46b74c535b8b8161352a758f7ff98b7c5ff96ec51a866ad"
  report <- "https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41282565.pdf"
  centres <- function(mask) {
    i <- which(mask)
    vapply(split(i, cumsum(c(TRUE, diff(i) > 1L))), mean, numeric(1L))
  }
  panel <- function(offset, bytes, labels, years) {
    img <- pacific_pdf_raster(pdf, sha, offset, bytes)
    # Calibrate against the centres of the printed axis ticks.
    x <- centres(img[2171, ] == 0)
    y <- rev(centres(img[, 248] == 0))
    stopifnot(length(x) == 20L, length(y) == length(labels),
              all(diff(x) %in% 134:135), max(abs(diff(diff(y)))) <= 1)
    columns <- round(approx(seq(1935, 2030, 5), x, years)$y)
    scale <- coef(lm(labels ~ y))

    # A horizontal cut across the box separates its three quantile bars
    # from the thinner whiskers. Black, blue and red have palette indices
    # 0, 3 and 68 respectively in F.30. F.31 stops before the red forecasts.
    quantiles <- function(col) {
      strip <- img[101:2140, col + (-3:3)]
      bars <- centres(rowSums(strip == 0 | strip == 3 | strip == 68) >= 6L)
      # Correct both ends for half the width of the four-pixel black stroke.
      tips <- range(which(rowSums(strip[, 3:5] == 0) >= 2L)) + c(1.5, -1.5)
      median <- if (length(bars) == 3L) bars[2] else NA_real_
      scale[1] + scale[2] * (100 + c(tips[2], median, tips[1]))
    }
    q <- t(vapply(columns, quantiles, numeric(3L)))
    data.frame(year = years, lwr = q[, 1], value = q[, 2], upr = q[, 3])
  }

  b <- panel(28634091, 50560, (0:4) * 50000, 1935:2024)
  r <- panel(28735337, 47549, (0:5) * 100000, 1935:2023)
  # Check the read-offs before replacing text values or excluding the
  # projection boundary. The four smallest boxes have overlapping bars.
  stopifnot(!anyNA(b), identical(r$year[is.na(r$value)], 1972:1975),
            abs(b$value[1] - 106053) < 210,
            max(abs(unlist(b[90, c("lwr", "value", "upr")]) - c(44390, 61965, 90825))) < 210,
            abs(r$value[r$year == 1952] - 401000) < 600)

  make_rows <- function(z, measure, figure, text_year, text_value) {
    ssb <- measure == "SSB"
    mixed <- z$year == text_year
    z$value[mixed] <- text_value
    reference <- paste(report, figure, "upper coastwide panel")
    notes <- paste(
      "R21v3 posterior median and 90% credible limits (5%, 95%).",
      if (ssb) "Reported female spawning biomass. Native reproductive-output definition unresolved. One pixel spans about 103 t."
      else "Age-0 recruitment, both sexes. One pixel spans about 285 thousand fish."
    )
    pacific_database_row("outputs", assessment_id = "dfo_pop_bc_2023",
      type = if (ssb) "biomass" else "recruitment", measure = measure,
      sex = if (ssb) "female" else "combined", region = "BC coast",
      year = z$year, age = if (ssb) NA_integer_ else 0L,
      value = ifelse(mixed, z$value, round(z$value, -2)),
      lwr = round(z$lwr, -2), upr = round(z$upr, -2),
      unit = if (ssb) "t" else "thousand fish",
      source_type = ifelse(mixed, "official_document", "digitized"),
      source_reference = ifelse(mixed, paste(reference, "and p. 226 (median)"), reference),
      notes = paste(ifelse(mixed, "Digitized fields: lwr, upr. Median from report text.",
                           "Digitized fields: value, lwr, upr."), notes))
  }
  rbind(make_rows(subset(b, year <= 2023), "SSB", "Figure F.30, p. 234,", 1935, 106053),
        make_rows(subset(r, !is.na(value)), "recruitment", "Figure F.31, p. 235,", 1952, 401000))
}

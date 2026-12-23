# ADAPT base run only. Pixel coordinates are measured from the top left
# of the original embedded rasters. See the source review for unit checks.
plaice_base_series <- function(cache) {
  source("data-raw/scripts/shared/pacific_figure.R", local = TRUE)
  main <- file.path(cache, "nafo_scr21_035_american_plaice_3lno.pdf")
  cases <- file.path(cache, "scr21-025.pdf")
  report_hash <- "74ae080e610be3e4c2a78a12964874e03bb51c5d964c3fdd2c618aaaf5cd5eb7"
  cases_hash <- "546ad6c25490e3fcad60d6e214870146d381d525030d562bff35fc583538e196"

  # Locate the vertex at each year using the two straight strokes that
  # meet there. Use only the central 60% of each stroke to avoid rounded
  # joins. Steep lines cover more vertical pixels and receive less weight.
  trace_line <- function(ink, x) {
    segments <- lapply(seq_len(length(x) - 1L), function(i) {
      dx <- x[i + 1L] - x[i]
      mid <- seq_len(ncol(ink)) - 0.5
      cols <- which(mid >= x[i] + 0.2 * dx & mid <= x[i] + 0.8 * dx)
      y <- vapply(cols, function(j) mean(which(ink[, j])) - 0.5, numeric(1))
      ok <- is.finite(y)
      stopifnot(sum(ok) >= 2L)
      fit <- lm.fit(cbind(1, mid[cols[ok]]), y[ok])$coefficients
      c(fit[1] + fit[2] * x[i + 0:1], 1 / (1 + abs(fit[2])))
    })
    line <- do.call(rbind, segments)
    y <- line[-1, 1] * line[-1, 3] + line[-nrow(line), 2] * line[-nrow(line), 3]
    c(line[1, 1], y / (line[-1, 3] + line[-nrow(line), 3]), line[nrow(line), 2])
  }

  # Axis calibration from the 1960 and 2020 ticks, the zero tick and a
  # labelled nonzero tick. The units below are kt, per year and millions.
  early <- function(offset, bytes, x, zero, scale, end) {
    img <- pacific_pdf_raster(main, report_hash, offset, bytes, 1280, 800, 3)
    # SCR 21/035 Figures 19-20. Use only years with one coincident trace
    # at the resolution of the chart, before the retrospective lines split.
    ink <- img[, , 1] < 50 & img[, , 2] < 50 & img[, , 3] < 50
    ink[669:800, ] <- FALSE
    columns <- seq(x[1], x[2], length.out = 61)[seq_len(end - 1959L)]
    (zero - trace_line(ink, columns)) / scale
  }
  late <- function(offset, bytes, x, zero, scale, start, rate = FALSE) {
    # SCR 21/025 Figure 3. The black solid BASE is above the alternative
    # mortality models for F, below them in the other three panels.
    img <- pacific_pdf_raster(cases, cases_hash, offset, bytes, 770, 550, 3)
    ink <- img[, , 1] < 135 & img[, , 1] == img[, , 2] & img[, , 1] == img[, , 3]
    ink[1:180, ] <- FALSE
    ink[432:550, ] <- FALSE
    columns <- seq(x[1], x[2], length.out = 61)[(start - 1959L):61]
    for (j in floor(min(columns)):ceiling(max(columns))) {
      rows <- which(ink[, j])
      if (length(rows)) {
        drop <- if (rate) rows > min(rows) + 8 else rows < max(rows) - 3
        ink[rows[drop], j] <- FALSE
      }
    }
    (zero - trace_line(ink, columns)) / scale
  }

  ssb <- c(early(5105385, 78506, c(190.1, 1181.6), 658.5, 596.5 / 250, 1994),
           late(492954, 35317, c(150.4, 690.5), 429.6, 307 / 200, 1995))
  f <- c(early(5184118, 102198, c(178.4, 1181), 658.5, 596.5 / 1.5, 1996),
         late(451425, 41307, c(142.4, 689.6), 427.5, 264, 1997, rate = TRUE))
  r <- c(early(5288180, 85163, c(225.3, 1183.7), 658.5, 596.5 / 300, 1992),
         late(564295, 41123, c(150.4, 690.5), 430.5, 363 / 300, 1993))
  n <- c(early(5373569, 68647, c(208.8, 1182.7), 658.5, 442 / 1000, 1994),
         late(528493, 35580, c(163.2, 690.5), 432.2, 292 / 1000, 1995))
  data.frame(year = 1960:2020, SSB = round(ssb, 1), recruitment = round(r, 1),
             total_numbers = round(n), Fbar = round(f, 3))
}

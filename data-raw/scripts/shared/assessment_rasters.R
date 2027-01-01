# Read the original embedded PDF rasters, without page rendering or resampling.
# Offsets, rows and columns in the figure calibrations are zero-based.
figure_file <- function(path, sha) {
  path <- unname(path)
  stopifnot(identical(digest::digest(readBin(path, "raw", file.size(path)),
    serialize = FALSE, algo = "sha256"), sha))
  function(offset, size, width = NULL, height = NULL, palette = NULL) {
    con <- file(path, "rb")
    on.exit(close(con))
    bytes <- function(pos, n) {
      seek(con, pos)
      readBin(con, "raw", n)
    }
    if (is.null(width)) return(jpeg::readJPEG(bytes(offset, size))[, , 1] * 255)
    z <- as.integer(memDecompress(bytes(offset, size), "gzip"))
    if (!is.null(palette)) {
      lut <- as.integer(memDecompress(bytes(palette[1], palette[2]), "gzip"))
      z <- lut[3 * z + 1L]
    } else {
      stopifnot(length(z) == 3 * width * height)
      z <- z[seq(1L, length(z), by = 3L)]
    }
    stopifnot(length(z) == width * height)
    matrix(z, nrow = height, byrow = TRUE)
  }
}

# Read the centre of a dark line and the outside edges of its shaded band.
# y gives the row at zero, step the number of pixels per plotted unit.
read_band <- function(img, x, y, step, rows, line, edge) {
  one <- function(column) {
    shade <- img[rows + 1, round(column) + 1]
    dark <- rows[shade < line]
    stopifnot(length(dark) > 0)
    centre <- mean(range(dark))
    light <- rows[shade >= edge]
    hi <- max(light[light < centre]) + 0.5
    lo <- min(light[light > centre]) - 0.5
    stopifnot(is.finite(hi), is.finite(lo))
    c(value = centre, lwr = lo, upr = hi)
  }
  v <- (y - t(vapply(x, one, numeric(3)))) / step
  stopifnot(all(v[, "lwr"] < v[, "value"]), all(v[, "value"] < v[, "upr"]))
  as.data.frame(v)
}

# Keep the original numerical rows. Read only the years absent from the text
# or tables, with a citation for the panel and the precision of the reading.
figure_rows <- function(id, type, measure, years, series, unit, panel, notes,
                        age = NA_real_, age_group = "", region = "") {
  if (is.numeric(series)) series <- data.frame(value = series, lwr = NA_real_, upr = NA_real_)
  stopifnot(length(years) == nrow(series), all(is.finite(series$value)))
  data.frame(assessment_id = id, type = type, measure = measure, fleet = "",
    survey = "", sex = "", region = region, season = "", year = years,
    age = age, age_group = age_group, value = series$value, se = NA_real_,
    lwr = series$lwr, upr = series$upr, unit = unit, source_type = "digitized",
    source_reference = panel, notes = notes, scenario = "", stringsAsFactors = FALSE)
}

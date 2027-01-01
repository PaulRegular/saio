# Underlying annual catch-at-age estimates. The pooled model compositions
# and biomass observations in FAR 2021/22 stay in their original form.
number_tables <- read.table(text = "
report page table series year first last n
2008/60 14 7 index 2008 2 18 17
2009/41 14 7 index 2009 2 24 23
2010/30 7 2 West 2009 3 17 15
2010/30 12 7 index 2010 2 18 17
2012/03 7 2 West 2010 3 18 16
2012/03 12 7 index 2011 3 21 19
2013/19 9 2 West 2011 2 23 22
2013/19 14 7 index 2012 2 24 23
2014/06 14 7 index 2013 2 23 20
2014/39 14 7 index 2014 2 19 18
2015/58 9 2 West 2014 2 19 18
2017/21 9 2 East 2015 2 17 16
2017/21 16 8 index 2016 2 22 21
2017/41 10 2 West 2016 1 24 24
2019/12 16 7 index 2018 3 26 24
2021/15 16 7 index 2020 2 23 22
", header = TRUE, stringsAsFactors = FALSE)

age_report <- function(code) {
  name <- paste0("far_", sub("/", "_", code), "_ages.pdf")
  f <- manifest$file[basename(manifest$file) == name]
  stopifnot(length(f) == 1L)
  f
}

# Early tables also print a Sub-Antarctic block with its own age column.
# Anchor on the left margin BEFORE stripping whitespace. A right-only
# continuation does not supply an older Chatham Rise age.
read_chatham_numbers <- function(spec) {
  pg <- strsplit(pdftools::pdf_text(age_report(spec$report))[spec$page], "\n")[[1]]
  start <- grep(paste0("^ *Table ", spec$table, ": +Calculated numbers"), pg)
  stopifnot(length(start) == 1L)
  heading <- paste(pg[start + 0:3], collapse = " ")
  survey <- spec$series == "index"
  station <- paste0("TAN", substr(spec$year, 3, 4), "01")
  stopifnot(grepl("hake", heading), grepl("Chatham Rise", heading),
            if (survey) grepl(station, heading) else
              grepl(spec$series, heading, ignore.case = TRUE) &&
              grepl(paste("April", spec$year), heading))
  hdr <- which(seq_along(pg) > start & grepl("^ *Age +Male", pg))[1]
  # A single space can be a thousands separator. Count and CV dashes
  # are missing values. An explicit zero remains zero, even with a CV.
  end <- which(seq_along(pg) > hdr & grepl("Measured males", pg))[1]
  lines <- chartr("\u2013", "-", pg[seq.int(hdr + 1L, end - 1L)])
  lines <- lines[grepl("^ {0,4}[0-9]+ +", lines)]
  number <- "([0-9]+(?: [0-9]{3})*|-) +([0-9]+[.][0-9]+|-)"
  rx <- paste0("^ {0,4}([0-9]+) +", number, " +", number, "(?: +|$)")
  x <- regmatches(lines, regexec(rx, lines, perl = TRUE))
  if (length(x) != spec$n || any(lengths(x) != 6L))
    stop("Unexpected Chatham Rise table layout in ", spec$report, " table ", spec$table)
  z <- do.call(rbind, x)[, -1L, drop = FALSE]
  z[z == "-"] <- NA_character_
  z <- matrix(as.numeric(gsub(" ", "", z)), ncol = 5L)
  age <- z[, 1L]
  stopifnot(min(age) == spec$first, max(age) == spec$last, all(diff(age) > 0))
  period <- if (survey) paste("January", spec$year) else
    paste("October", spec$year - 1, "to April", spec$year)
  where <- if (survey) "Chatham Rise core 200-800 m" else
    paste(spec$series, "Chatham Rise")
  description <- if (survey)
    paste(station, "estimated numbers available to the trawl in the core strata.") else
    "Observer estimates for the period sampled. Annual model catch is in tonnes."
  source <- paste0("Fisheries New Zealand FAR ", spec$report, ", Table ",
                   spec$table, " (PDF p. ", spec$page, "), ", where, ", ", period)
  do.call(rbind, lapply(1:2, function(k) {
    sex <- c("male", "female")[k]
    n <- z[, 2L * k]
    cv <- z[, 2L * k + 1L]
    stopifnot(all(is.na(cv) | !is.na(n)))
    tag <- paste("HAK4", if (survey) station else spec$series, spec$year, sex, sep = "_")
    make <- function(value, cv_row) {
      keep <- !is.na(value)
      a <- input(if (survey) "index" else "catch",
        if (cv_row) "numbers_at_age_cv" else "numbers_at_age",
        if (cv_row) "relative_scale" else if (survey) "index_scale" else "numbers",
        value[keep],
        if (cv_row) "ratio" else if (survey) "number (index scale, multiplier not stated)" else
          "numbers at age (multiplier not stated)",
        source, year = spec$year, age = age[keep],
        fleet = if (!survey) spec$series else NA, survey = if (survey) survey_name else NA,
        sex = sex, group = tag, note = paste(description,
          if (cv_row) "CV of the published age estimate." else "Published numbers by sex.",
          "Support for the pooled age composition. Do not add as independent observations."))
      a$season <- if (survey) "January" else "October-April"
      a$region <- where
      a
    }
    rbind(make(n, FALSE), make(cv, TRUE))
  }))
}
support_numbers <- do.call(rbind, lapply(seq_len(nrow(number_tables)), function(i)
  read_chatham_numbers(number_tables[i, ])))

# FAR 2019/12 shows both sexes on separate axes with a common scale.
# Preserve the drawn positive rectangles only. The calibration uses each
# panel's vertical line in the page content stream, not the sum of the bars.
age_figure <- age_report("2019/12")
age_pdf <- readBin(age_figure, "raw", n = file.size(age_figure))

# Six ordinary Flate streams in this exact, checksum-verified PDF.
age_stream <- function(object) {
  header <- paste0("\r", object, " 0 obj\r")
  offset <- grepRaw(header, age_pdf, fixed = TRUE, all = TRUE)
  stopifnot(length(offset) == 1L)
  start <- offset + nchar(header)
  marker <- start + grepRaw("stream", age_pdf[start:(start + 200)], fixed = TRUE)[1] - 1L
  meta <- rawToChar(age_pdf[start:(marker - 1L)])
  stopifnot(grepl("/FlateDecode", meta, fixed = TRUE))
  n <- as.integer(sub(".*/Length *([0-9]+).*", "\\1", meta))
  stopifnot(n > 0, n < 100000L)
  pos <- marker + 6L
  if (age_pdf[pos] == as.raw(13)) pos <- pos + 1L
  if (age_pdf[pos] == as.raw(10)) pos <- pos + 1L
  bytes <- memDecompress(age_pdf[pos:(pos + n - 1L)], "gzip")
  strsplit(rawToChar(bytes[bytes != as.raw(0)]), "[\r\n]+", useBytes = TRUE)[[1]]
}

age_distribution <- function(object, page, figure, years, axis_top, y_scale, rectangles) {
  operators <- age_stream(object)
  rec <- grep("^[0-9.]+ [0-9.]+ [0-9.]+ [0-9.]+ re$", operators, useBytes = TRUE)
  # Each white fill is followed by a separate black outline. Read once.
  rec <- rec[operators[rec + 1L] == "f"]
  box <- read.table(text = operators[rec])[, 1:4]
  box <- subset(box, V3 > 7 & V3 < 8)
  # The axis strokes occur in left/right pairs, in printed order. Their
  # local coordinate scale differs from the page coordinates of the fills.
  ticks <- grep("^0 -?[2345][0-9][.][0-9]+ l$", operators, value = TRUE, useBytes = TRUE)
  spans <- abs(read.table(text = ticks)$V2) * y_scale
  stopifnot(nrow(box) == rectangles, nrow(box) > 0L, all(box$V4 > 0),
            length(spans) == 2 * length(years), all(abs(spans[seq(1,length(spans),2)] - spans[seq(2,length(spans),2)]) < .01))
  baseline <- sort(unique(box$V2), decreasing = TRUE)
  stopifnot(length(baseline) == length(years), all(diff(baseline) < -58))
  row <- match(box$V2, baseline)
  # Ages 5, 10, 15, 20 and 25 are labelled. The 25 bar centres are
  # 7.38 pt apart in each sex panel, starting at ~111.6 and 325.95 pt.
  centre <- box$V1 + box$V3 / 2
  left <- centre < 300
  bin <- (centre - ifelse(left, 111.6, 325.95)) / 7.38
  stopifnot(max(abs(bin - round(bin))) < .08, all(round(bin) %in% 0:24))
  data.frame(year = years[row], figure, page,
             series = switch(figure, A1 = "West", A2 = "East", A5 = "index"),
             age = as.integer(round(bin) + 1), sex = ifelse(left, "male", "female"),
             value = round(box$V4 * axis_top / spans[2L * row], 3L))
}
plotted <- rbind(
  age_distribution(119,39,"A1",c(1992,1994:2002),.20,.9916,314),
  age_distribution(122,40,"A1",c(2003:2006,2008:2011,2014,2016),.20,1,292),
  age_distribution(125,41,"A2",c(1992,1995,1997,1998,2001,2004,2007,2015),.14,.99887,264),
  age_distribution(146,48,"A5",c(1989,1992:2000),.08,.99887,376),
  age_distribution(149,49,"A5",2001:2010,.08,.99887,314),
  age_distribution(152,50,"A5",c(2011:2014,2016,2018),.08,1,186)
)
stopifnot(!anyDuplicated(plotted[c("series","year","sex","age")]))
# The 1989 predecessor is outside the assessment's Tangaroa selection.
# Where a matching expanded numerical table exists it takes precedence.
series_year <- function(z) paste(z$series, z$year)
bars_only <- plotted[plotted$year >= 1992 &
                     !(series_year(plotted) %in% series_year(number_tables)), ]
age_bars <- function(d) {
  survey <- d$series[1] == "index"
  yr <- d$year[1]
  label <- if (survey) "Chatham Rise core 200-800 m" else paste(d$series[1], "Chatham Rise")
  period <- if (survey) paste("January", yr) else paste("October", yr - 1, "to April", yr)
  source <- paste0("Fisheries New Zealand FAR 2019/12 Figure ", d$figure[1],
                   " (PDF p. ", d$page[1], "), ", label, ", ", period)
  id_age <- paste("HAK4", d$figure, yr, d$sex, sep = "_")
  note <- if (survey)
    "Scaled numbers available to the trawl. Reading precision about 0.002 million." else
    "Joint number proportions. Reading precision about 0.004. Positive bars may not sum to one."
  a <- input(if (survey) "index" else "catch",
             if (survey) "numbers_at_age" else "proportion_at_age",
             if (survey) "numbers" else "proportion_numbers", d$value,
             if (survey) "million fish" else "proportion", source,
             year = yr, age = d$age, sex = d$sex,
             fleet = if (survey) NA else d$series[1],
             survey = if (survey) survey_name else NA, group = id_age,
             origin = "digitized",
             change = "Vector bar height divided by axis span times labelled maximum. Rounded to 0.001.",
             note = paste(note, "Unresolved small bars omitted. No normalization.",
                          "Support for pooled ages, not independent observations."))
  a$region <- label
  a$season <- if (survey) "January" else "October-April"
  a
}
support_bars <- do.call(rbind, lapply(split(bars_only, series_year(bars_only)), age_bars))
inputs <- rbind(inputs, support_numbers, support_bars)

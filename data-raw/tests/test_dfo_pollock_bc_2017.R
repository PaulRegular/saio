# Cross-check the 2017 Model Average Composites, not the example fits.
source("data-raw/scripts/shared/read_curation_database.R")
db <- .saio_local_tables("database")
stocks <- paste0("dfo_pollock_bc_", c("north", "south"))
ids <- paste0(stocks, "_2017")
read <- function(name) db$read(name, ids, "assessment_id")
assessments <- read("assessments")
inputs <- read("inputs")
outputs <- read("outputs")
assumptions <- read("assumptions")
candidates <- read.csv("database/candidates.csv")
manifest <- read.csv("data-raw/provenance/shared/dfo_pollock_bc/sources.csv")
stopifnot(setequal(manifest$file, c("40987395.pdf", "40712205.pdf")))
for (j in 1:2) {
  path <- file.path("source_cache/shared/dfo_pollock_bc", manifest$file[j])
  stopifnot(file.size(path) == manifest$bytes[j],
            as.character(openssl::sha256(readBin(path, "raw", file.size(path)))) ==
              manifest$sha256[j])
}

for (i in 1:2) {
  a <- subset(assessments, assessment_id == ids[i])
  cnd <- subset(candidates, candidate_unit_id == stocks[i])
  stopifnot(nrow(a) == 1, a$stock_id == stocks[i], a$model_family == "iSCAM",
            grepl("Model Average Composite", a$model_version),
            a$is_applied, a$is_current, a$terminal_year == 2016, a$estimate_terminal_year == 2017,
            a$inputs_status == "partial", a$outputs_status == "partial",
            nrow(cnd) == 1, cnd$matched_stock_id == stocks[i], cnd$import_status == "partial")
  x <- subset(inputs, assessment_id == ids[i])
  y <- subset(outputs, assessment_id == ids[i])
  h <- subset(assumptions, assessment_id == ids[i])
  stopifnot(all(x$region == cnd$assessment_area), all(y$region == cnd$assessment_area),
            all(grepl("40987395.pdf", c(x$source_reference, y$source_reference, h$source_reference))),
            all(is.na(x$age)), all(is.na(y$age)),
            identical(as.numeric(h$value[h$component == "M"]),
                      if (i == 1) c(.3,.35,.3) else c(.3,.3,.25,.25,.35,.35)),
            all(as.numeric(h$value[h$component == "F"]) == if (i == 1) rep(3,3) else rep(3:4,3)))

  # Five-year averages independently reported in Tables 3 and 5.
  ct <- subset(x, measure == "catch_biomass")
  stopifnot(nrow(ct) == 50, all(ct$year == 1967:2016), all(ct$unit == "t"),
            all(ct$value[ct$year %in% c(1967,1993,1997,2015,2016)] ==
                  if (i == 1) c(68,4447,612,1532,1532) else c(7,4498,396,2420,2420)),
            round(mean(ct$value[ct$year %in% 2011:2015])) == c(992,3256)[i])
  b <- subset(x, measure == "total_biomass")
  p <- subset(x, measure == "relative_biomass_index")
  cv <- subset(x, measure == "biomass_index_cv")
  stopifnot(nrow(b) == c(32,24)[i], all(b$unit == "t"),
            identical(cv$survey,head(b$survey,-1)), identical(cv$year,head(b$year,-1)), cv$value[1] == .467,
            all(b$year[b$survey == "GIG Historical"] == c(1967,1969,1971,1973,1976,1977,1984,1994,1995)),
            all(b$value[b$survey == "GIG Historical"] == c(141,792,1432,2628,5669,2486,1284,1312,540)),
            sum(x$source_type == "digitized") == 1,
            grepl("GB Reed observed circle", x$source_reference[x$source_type == "digitized"]),
            all(p$year == 1996:2015), all(p$unit == "relative index"),
            all(p$value[c(1,10,20)] == if (i == 1) c(3.005,1.370,1.119) else c(.753,1.149,3.525)))
  if (i == 1) {
    stopifnot(all(b$value[b$survey == "HS Synoptic"] == c(1750,1394,1028,1073,1828,1972)),
              all(b$value[b$survey == "WCHG Synoptic"] == c(31,15.7,34.3,38.4,67.2,61.8)),
              b$value[b$survey == "HS Assemblage" & b$year == 1995] == 425)
  } else {
    stopifnot(all(b$value[b$survey == "WCVI Synoptic"] == c(569,28,7,1598,489,1121,237)),
              all(b$value[b$survey == "QCS Synoptic"] == c(254,335,648,518,372,2671,1667,2114)))
  }
  w <- subset(x, measure == "mean_body_weight")
  stopifnot(nrow(w) == c(26,31)[i], all(w$unit == "kg/fish"),
            w$value[w$year == 2016] == c(1.15487,.29197)[i],
            abs(exp(mean(log(w$value))) - c(1.05594,.52052)[i]) < .00001)
  s <- subset(y, measure == "SSB")
  u <- subset(y, measure == "harvest_rate")
  stopifnot(nrow(y) == 4L, nrow(s) == 1L, nrow(u) == 1L,
            s$year == 2017, s$unit == "t", s$value == c(6185,28923)[i],
            s$lwr == c(2621,12737)[i], s$upr == c(13927,317629)[i],
            u$year == 2016, u$value == c(.214,.0829)[i], u$unit == "proportion",
            y$value[y$measure == "LRP"] == c(2051,6520)[i],
            y$value[y$measure == "USR"] == c(4101,13041)[i],
            all(y$lwr <= y$value & y$value <= y$upr),
            all(grepl("5th and 95th", y$notes)))
}
cat("BC North and South pollock composites verified.\n")

# Check both base cases against DFO Research Document 2016/009.
source("data-raw/scripts/shared/read_curation_database.R")
db <- .saio_local_tables("database")
stocks <- paste0("dfo_rock_sole_", c("5ab", "5cd"))
ids <- paste0(stocks, "_2013")
read <- function(name) db$read(name, ids, "assessment_id")
assessments <- read("assessments")
inputs <- read("inputs")
outputs <- read("outputs")
assumptions <- read("assumptions")
candidates <- read.csv("database/candidates.csv")
manifest <- read.csv("data-raw/provenance/shared/dfo_rock_sole_bc/sources.csv")
stopifnot(setequal(manifest$file, c("363948.pdf", "364200.pdf")))
for (j in 1:2) {
  path <- file.path("source_cache/shared/dfo_rock_sole_bc", manifest$file[j])
  stopifnot(file.size(path) == manifest$bytes[j],
            as.character(openssl::sha256(readBin(path, "raw", file.size(path)))) ==
              manifest$sha256[j])
}

for (i in 1:2) {
  a <- subset(assessments, assessment_id == ids[i])
  cnd <- subset(candidates, candidate_unit_id == stocks[i])
  stopifnot(nrow(a) == 1, a$stock_id == stocks[i], a$model_family == "Awatea",
            a$is_applied, a$is_current, a$terminal_year == 2013, a$estimate_terminal_year == 2014,
            a$inputs_status == "partial", a$outputs_status == "partial",
            nrow(cnd) == 1, cnd$matched_stock_id == stocks[i], cnd$import_status == "partial")
  x <- subset(inputs, assessment_id == ids[i])
  y <- subset(outputs, assessment_id == ids[i])
  h <- subset(assumptions, assessment_id == ids[i])
  stopifnot(all(x$region == cnd$assessment_area), all(y$region == cnd$assessment_area),
            all(grepl("363948.pdf", c(x$source_reference, y$source_reference, h$source_reference))))

  # A.8 female column, checked against the independent five-year averages in F.2/F.12.
  ct <- subset(x, measure == "catch_biomass")
  last_five <- if (i == 1) 2008:2012 else 2009:2013
  stopifnot(all(ct$year == 1945:2013), all(ct$unit == "t"), all(ct$sex == "female"),
            all(ct$value[ct$year %in% c(1945, 1966, 1996, 2012, 2013)] ==
                  if (i == 1) c(20, 1100, 346, 329, 329) else c(124, 2511, 712, 477, 480)),
            round(mean(ct$value[ct$year %in% last_five])) == c(316, 577)[i])
  b <- subset(x, measure == "total_biomass")
  p <- subset(x, measure == "relative_biomass_index")
  cv <- subset(x, measure == "biomass_index_cv")
  stopifnot(nrow(b) == c(7, 16)[i], nrow(cv) == nrow(b), all(b$unit == "t"),
            all(c(b$sampling_time, p$sampling_time) == .5),
            all(as.numeric(h$value[h$setting == "process_cv"]) ==
                  if (i == 1) c(.25,.2) else c(.35,.2,.2,.3)))
  if (i == 1) {
    stopifnot(all(b$value == c(738,1518,1024,651,787,949,815)), cv$value[1] == .2489,
              all(p$year == 1966:2012), all(p$value[c(1,15,47)] == c(2.031,1.216,1.022)),
              all(x$value[x$type == "M"] == .2), all(x$age[x$type == "M"] == 1:12))
  } else {
    stopifnot(all(b$value[b$survey == "HS Assemblage"] ==
                    c(1052,1205,4510,1665,2469,1520,2765,1678,2247,1702,4888)),
              all(b$value[b$survey == "HS Synoptic"] == c(2061,1963,1868,2317,4424)),
              cv$value[16] == .2052, all(p$year == 1954:2012),
              all(p$value[c(1,42,43,52,59)] == c(2.691,.608,.798,1.851,.854)),
              !any(x$type == "M"), y$value[y$measure == "natural_mortality_average_parameter"] == .2514)
  }
  m <- subset(x, measure == "maturity_at_age")
  stopifnot(all(m$sex == "female"), all(m$age == 1:12),
            all(m$value == c(0,.03077,.06406,.1667,.3954,.5842,.7914,.9466,1,1,1,1)),
            as.numeric(h$value[h$setting == "growth_Linf_cm"]) == c(53.081,46.439)[i])

  # Independent readings from the labelled panels, including the 12+ bin.
  z <- subset(x, measure == "proportion_at_age")
  totals <- tapply(z$value, z$observation_id, sum)
  dot <- function(name, age) {
    d <- z$value[z$observation_id == name & z$age == age]
    stopifnot(length(d) == 1)
    d
  }
  stopifnot(nrow(z) == c(142, 298)[i], length(totals) == c(16,32)[i],
            all(z$source_type == "digitized"), all(z$sampling_time == .5),
            all(z$value > 0), all(z$age %in% 1:12), all(z$sex == "female"),
            all(totals > .97 & totals < 1.03), !anyDuplicated(z[c("observation_id", "age")]))
  if (i == 1) {
    stopifnot(abs(dot("Trawl 1992",5) - .23) < .005, abs(dot("Trawl 2003",5) - .42) < .005,
              abs(dot("Trawl 2010",4) - .41) < .005, abs(dot("QCS Synoptic 2003",12) - .175) < .005,
              abs(dot("QCS Synoptic 2011",4) - .205) < .005)
  } else {
    stopifnot(abs(dot("Trawl 1978",4) - .24) < .006, abs(dot("Trawl 2010",12) - .15) < .006,
              abs(dot("HS Assemblage 2003",4) - .27) < .005, abs(dot("HS Synoptic 2005",6) - .245) < .005,
              abs(dot("HS Synoptic 2011",12) - .127) < .005)
  }

  # Compare panel readings to the summary tables, plotted peaks and troughs.
  s <- subset(y, measure == "SSB")
  r <- subset(y, measure == "recruitment")
  u <- subset(y, measure == "harvest_rate")
  stopifnot(setequal(s$year, 1945:2014), all(s$unit == "t"), all(y$sex == "female"),
            s$value[s$year == 2014] == c(2776,15385)[i],
            s$lwr[s$year == 2014] == c(1977,9949)[i], s$upr[s$year == 2014] == c(3779,24724)[i],
            s$year[which.min(s$value)] == c(1998,2001)[i],
            abs(s$value[s$year == 1980] - c(3000,9600)[i]) < 250,
            abs(s$value[s$year == 2013] - c(2600,14500)[i]) < 250,
            setequal(s$year[s$source_type == "official_table"], c(1945,2014)),
            all(r$year == 1945:2013), all(r$age == 1), all(r$unit == "thousand fish"),
            r$year[which.max(r$value)] == c(2000,1989)[i],
            abs(max(r$value) - c(6100,34000)[i]) < 400,
            abs(r$value[1] - c(2900,25500)[i]) < 400,
            abs(r$value[69] - c(2600,17000)[i]) < 400,
            setequal(u$year, 1945:2013), u$year[which.max(u$value)] == c(2003,1991)[i],
            u$value[u$year == 2013] == c(.11,.039)[i],
            all(y$lwr <= y$value & y$value <= y$upr),
            all(grepl("95%", y$notes[y$source_type == "digitized"])),
            all(grepl("5th and 95th", y$notes[y$source_type == "official_table"])))
}
cat("Both 2013 BC rock sole cases verified.\n")

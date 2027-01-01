# Independent checks against DFO Research Document 2021/014 for the two
# 2018 BC redstripe rockfish base cases. Run from the SAIO root.
source("data-raw/scripts/shared/read_curation_database.R")
db <- .saio_local_tables("database")
stock_ids <- paste0("dfo_redstripe_bc_", c("north", "south"))
ids <- paste0(stock_ids, "_2018")
get_rows <- function(name) db$read(name, ids, "assessment_id")
assessments <- get_rows("assessments")
inputs <- get_rows("inputs")
outputs <- get_rows("outputs")
assumptions <- get_rows("assumptions")
candidates <- read.csv("database/candidates.csv")
manifest <- read.csv("data-raw/provenance/shared/dfo_redstripe_bc_2018/sources.csv")
for (j in 1:2) {
  path <- file.path("source_cache/shared/dfo_redstripe_bc_2018", manifest$file[j])
  stopifnot(file.size(path) == manifest$bytes[j],
            as.character(openssl::sha256(readBin(path, "raw", file.size(path)))) ==
              manifest$sha256[j])
}
for (i in 1:2) {
  a <- subset(assessments, assessment_id == ids[i])
  cnd <- subset(candidates, candidate_unit_id == stock_ids[i])
  stopifnot(nrow(a) == 1, a$stock_id == stock_ids[i], grepl("Run 16", a$model_version),
            a$terminal_year == 2017, a$estimate_terminal_year == 2018,
            a$inputs_status == "partial", a$outputs_status == "partial",
            nrow(cnd) == 1, cnd$matched_stock_id == stock_ids[i], cnd$import_status == "partial")
  x <- subset(inputs, assessment_id == ids[i])
  y <- subset(outputs, assessment_id == ids[i])
  h <- subset(assumptions, assessment_id == ids[i])
  stopifnot(all(x$region == c("PMFC 5DE", "PMFC 3CD5ABC")[i]),
            all(grepl("40987449.pdf", x$source_reference)),
            all(grepl("40987449.pdf", y$source_reference)),
            all(grepl("40987449.pdf", h$source_reference)))
  # A.4 combined removals. Tables F.5 and F.19 report rounded 2013-17 means.
  ct <- subset(x, measure == "catch_biomass")
  stopifnot(all(ct$year == 1940:2017), all(ct$unit == "t"),
            ct$value[1] == c(.003, 2)[i], ct$value[ct$year == 1966] == c(999, 1446)[i],
            ct$value[ct$year == 2017] == c(125, 754)[i],
            round(mean(ct$value[ct$year >= 2013])) == c(109, 732)[i])
  b <- subset(x, measure == "total_biomass")
  p <- subset(x, measure == "relative_biomass_index")
  cv <- subset(x, measure == "biomass_index_cv")
  stopifnot(nrow(b) == c(13, 31)[i], all(b$unit == "t"), all(b$sampling_time == .5),
            all(p$year == 1996:2017), all(p$sampling_time == .5),
            p$value[1] == c(.862, .997)[i], p$value[22] == c(3.892, 1.504)[i],
            nrow(cv) == nrow(p) + nrow(b), all(cv$value > 0))
  if (i == 1) {
    stopifnot(all(b$value[b$survey == "HS Synoptic"] == c(102, 17, 23, 655, 401, 169, 49)),
              all(b$value[b$survey == "WCHG Synoptic"] == c(100, 197, 501, 284, 669, 1082)))
  } else {
    stopifnot(all(b$value[b$survey == "WCVI Triennial"] ==
                  c(8632, 14402, 6341, 9153, 1292, 3245, 2309)),
              b$value[b$survey == "GIG Historical" & b$year == 1994] == 1110,
              b$value[b$survey == "QCS Synoptic" & b$year == 2011] == 2729,
              b$value[b$survey == "WCVI Synoptic" & b$year == 2012] == 7437)
  }
  m <- subset(x, measure == "maturity_at_age")
  stopifnot(all(m$sex == "female"), all(m$age == 1:40),
            all(m$value == c(rep(0, 4), .34821, .52490, .71552, .88203, .98323, rep(1, 31))),
            all(as.numeric(h$value[h$setting == "growth_Linf_cm"]) ==
                if (i == 1) c(40.6, 33.9) else c(37.9, 31.1)))
  # Independent readings of the solid observed mean-age points in F.19 and
  # F.81. These are ages in years, not the plotted proportion coordinates.
  z <- subset(x, measure == "proportion_at_age")
  panels <- split(z, z$observation_id)
  totals <- vapply(panels, function(d) sum(d$value), numeric(1))
  stopifnot(nrow(z) == c(603, 1672)[i], length(panels) == c(17, 38)[i],
            all(z$source_type == "digitized"), all(z$sampling_time == .5),
            all(z$value > 0), all(z$age %in% 1:40), all(totals > .97 & totals < 1.003),
            all(vapply(panels, nrow, integer(1)) < 80),
            !anyDuplicated(z[c("observation_id", "sex", "age")]))
  age_at <- function(series, year) {
    d <- panels[[paste(series, year)]]
    weighted.mean(d$age, d$value)
  }
  expected <- if (i == 1) c(15.9, 20.4, 16.5, 15.1, 15.0) else
    c(19.7, 20.9, 12.3, 16.3, 9.4, 19.3)
  observed <- if (i == 1) c(
    age_at("Combined fishery", 1998), age_at("Combined fishery", 2003),
    age_at("Combined fishery", 2011), age_at("HS Synoptic", 2009),
    age_at("WCHG Synoptic", 2016)
  ) else c(
    age_at("Combined fishery", 1990), age_at("Combined fishery", 2000),
    age_at("Combined fishery", 2016), age_at("GIG Historical", 1994),
    age_at("WCVI Synoptic", 2016), age_at("QCS Synoptic", 2004)
  )
  stopifnot(all(abs(observed - expected) < .15))

  ssb <- subset(y, measure == "SSB")
  rec <- subset(y, measure == "recruitment")
  mort <- subset(y, measure == "natural_mortality_average_parameter")
  stopifnot(setequal(ssb$year, 1940:2018), all(ssb$unit == "t"), all(ssb$sex == "female"),
            ssb$value[ssb$year == 2018] == c(6500, 16235)[i],
            ssb$lwr[ssb$year == 2018] == c(4193, 10700)[i],
            ssb$upr[ssb$year == 2018] == c(11079, 28967)[i],
            ssb$year[which.min(ssb$value)] == c(1999, 2004)[i],
            abs(min(ssb$value) / ssb$value[ssb$year == 1940] - c(.48, .386)[i]) < .01,
            all(is.na(ssb$lwr[ssb$source_type == "digitized"])),
            all(rec$year == 1940:2017), all(rec$age == 1), all(rec$unit == "thousand fish"),
            all(rec$source_type == "digitized"), all(rec$lwr < rec$value & rec$value < rec$upr),
            rec$year[which.max(rec$value)] == c(1996, 2001)[i],
            abs(max(rec$value) - c(27000, 49000)[i]) < 600,
            abs(rec$value[rec$year == 1940] - c(2800, 11600)[i]) < 200,
            abs(rec$value[rec$year == 2017] - c(2700, 10600)[i]) < 200,
            mort$value[mort$sex == "female"] == c(.1059, .09794)[i],
            mort$value[mort$sex == "male"] == c(.1182, .1303)[i])
}
cat("Both DFO redstripe rockfish Run 16 cases verified.\n")

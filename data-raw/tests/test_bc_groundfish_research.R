# Run from the SAIO repository root, with both caches. Keep the historical
# posterior checks separate from the newly recovered full-ensemble plots.
local({
  source("data-raw/scripts/shared/read_curation_database.R", local = TRUE)
  source("data-raw/scripts/dfo_petrale_bc/bc_petrale_ensemble.R", local = TRUE)
  source("data-raw/scripts/dfo_pop_bc/bc_pop_native_additions.R", local = TRUE)
  ids <- c("dfo_petrale_bc_2024", "dfo_pop_bc_2023")
  read <- .saio_local_tables("database")$read
  inputs <- read("inputs", ids, "assessment_id")
  outputs <- read("outputs", ids, "assessment_id")
  assessment <- read("assessments", ids, "assessment_id")
  stopifnot(nrow(assessment) == 2L, all(assessment$terminal_year == 2023),
            all(assessment$inputs_status == "partial"), all(assessment$outputs_status == "partial"),
            !any(outputs$measure %in% c("numbers_at_age", "fishing_mortality_at_age")))
  # Compare the complete table additions. Numeric equality allows only
  # serialization error in source CSV values. Column order is immaterial.
  compare <- function(x, expected, fields) {
    key <- function(z) do.call(paste, z[fields])
    pos <- match(key(expected), key(x))
    stopifnot(nrow(x) == nrow(expected), !anyDuplicated(key(x)), !anyDuplicated(key(expected)),
              !anyNA(pos))
    for (field in intersect(names(x), names(expected))) {
      a <- x[[field]][pos]
      b <- expected[[field]]
      if (is.numeric(b)) stopifnot(isTRUE(all.equal(as.numeric(a), as.numeric(b), tolerance = 1e-11)))
      else stopifnot(identical(as.character(a), as.character(b)))
    }
  }
  pet <- subset(outputs, assessment_id == ids[1])
  new <- subset(pet, scenario %in% c("ensemble", "baseM", "lowM", "highM"))
  compare(new, bc_petrale_research_outputs(), c("measure", "year", "scenario"))
  stopifnot(nrow(new) == 366L, all(is.na(new$se)),
            nrow(subset(pet, measure == "SSB" & source_type == "derived_source_output")) == 87L,
            all(table(new$scenario[new$type == "parameter"]) == 17L))
  series <- function(metric) {
    z <- subset(new, measure == metric & scenario == "ensemble")
    z <- z[order(z$year),]
    stopifnot(identical(as.integer(z$year), 1938:2023), all(z$value > 0),
              all(z$region == "BC coast"), all(is.na(z$lwr) == is.na(z$upr)),
              all(is.na(z$lwr) | (z$lwr < z$value & z$value < z$upr)))
    z
  }
  b <- series("SSB")
  r <- series("recruitment")
  f <- series("fishing_mortality_summary")
  stopifnot(all(b$sex == "female" & b$unit == "t"), all(b$source_type == "digitized"),
            all(r$sex == "combined" & r$age == 0 & r$unit == "thousand fish"),
            all(r$source_type == "digitized"), all(is.na(r$lwr)),
            all(grepl("Fig. 51", r$source_reference, fixed = TRUE)),
            all(grepl("conflict", r$notes)), all(is.na(f$age)), all(f$unit == "per year"),
            all(f$source_type[1:85] == "digitized"), f$source_type[86] == "official_table",
            f$value[86] == .022, f$lwr[86] == .013, f$upr[86] == .036,
            f$year[which.max(f$value)] == 1948, abs(max(f$value) - .29) < .003,
            abs(f$value[37] - .267) < .003, abs(f$value[1] - .002) < .002,
            b$year[which.min(b$value)] %in% 1976:1978, r$year[which.max(r$value)] == 2015)
  # Independent manual reads of Figure 51, p. 50. Match paired points,
  # not separate high-ranked observations. Include out-of-calibration years
  # at the start, middle and end plus the sharp 2011 local maximum.
  year <- c(1938, 1948, 1996, 1998, 2005, 2006, 2011, 2014, 2015, 2016, 2023)
  tonnes <- c(18250, 9850, 2600, 2850, 5000, 5250, 7250, 8500, 8400, 8300, 16400)
  thousands <- c(8700, 7300, 7800, 13500, 24700, 13000, 8600, 11200, 48400, 33400, 8000)
  pos <- match(year, b$year)
  stopifnot(max(abs(b$value[pos] - tonnes)) <= 250, max(abs(r$value[pos] - thousands)) <= 500)
  # Validate each plotted pair against an independently calibrated copy of
  # the blue scatter, allowing point radius, two raster readings and rounding.
  pdf <- "source_cache/dfo_petrale_bc/dfo_petrale_bc_2024/Fs70-5-2026-068-eng.pdf"
  raw <- readBin(pdf, "raw", file.info(pdf)$size)
  img <- array(as.integer(memDecompress(raw[2514711 + 1:47384], "gzip")), c(3,1311,546))
  for (j in seq_len(nrow(r))) {
    x <- round(363.5 + (b$value[j] - 5000) * 578 / 10000)
    y <- round(481.5 - r$value[j] * 465 / 50000)
    patch <- img[,x+(-10:10),y+(-6:6)]
    stopifnot(any(patch[1,,] < 100 & patch[3,,] > patch[1,,] * 2.5))
  }
  comp <- subset(new, measure == "SSB" & scenario != "ensemble")
  stopifnot(all(comp$year == 2024), all(comp$source_type == "official_table"),
            all(comp$value[match(c("baseM","lowM","highM"),comp$scenario)] == c(17193,13596,21096)),
            !any(new$measure == "recruitment" & new$scenario != "ensemble"),
            subset(new, measure == "msy" & scenario == "ensemble")$value == 1352,
            subset(new, measure == "Steepness" & scenario == "highM")$value == .601)
  # R21v3. All 143 native age samples, including the five age-bearing
  # surveys, use key 3. The six biomass series do not apply age error.
  i <- subset(inputs, assessment_id == ids[2])
  a <- subset(i, measure == "proportion_at_age")
  z <- subset(i, measure %in% c("age_error_mean_age", "ageing_error_sd"))
  src <- readLines("source_cache/dfo_pop_bc/dfo_pop_bc_2023/native/data.21.01.ss")
  start <- grep("N_ageerror_definitions", src, fixed = TRUE)
  k <- as.matrix(read.table(text = src[start + 6:7], comment.char = "#"))
  stopifnot(nrow(a) == 17160L, all(a$age_error == 3), sum(a$type == "catch") == 103L*120L,
            sum(a$type == "index") == 40L*120L, nrow(z) == 122L, all(z$age_error == 3),
            all(is.na(z$year)), all(z$unit == "years"), all(z$source_type == "native_model"),
            all(is.na(i$age_error[i$type == "index" & i$measure == "total_biomass"])))
  for (m in 1:2) {
    x <- subset(z, measure == c("age_error_mean_age", "ageing_error_sd")[m])
    stopifnot(setequal(x$age, 0:60), max(abs(x$value[match(0:60,x$age)] - k[m,])) < 1e-10)
  }
  po <- subset(outputs, assessment_id == ids[2] & scenario == "R21v3")
  rebuilt <- bc_pop_native_additions()
  compare(z, rebuilt$inputs, c("measure","age"))
  compare(po, rebuilt$outputs, c("measure","region","year"))
  stopifnot(all(grepl("90% credible",po$notes,fixed=TRUE)), all(is.na(po$se)),
            nrow(po) == 36L, all(po$lwr < po$value & po$value < po$upr))
  cw <- subset(po, region == "BC coast")
  stopifnot(subset(cw,measure == "msy")$value == 4865,
            subset(cw,measure == "Bmsy")$lwr == 16692,
            subset(cw,measure == "exploitation_rate")$value == .02749,
            !any(cw$measure == "fishing_mortality_summary"))
  for (area in c("3CD","5ABC","5DE")) {
    native <- read.csv(paste0("source_cache/dfo_pop_bc/dfo_pop_bc_2023/reporting/subarea",area,".csv"))
    x <- subset(po, region == area & measure == "fishing_mortality_summary")
    stopifnot(x$year == 2023, is.na(x$age),
              max(abs(c(x$lwr,x$value,x$upr) - native$Fprev[c(1,3,5)])) < 1e-10)
  }
  cat("BC petrale ensemble and component outputs, POP age-error inputs and reference points passed.\n")
})

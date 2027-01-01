# Each area is a separate management assessment with a composite posterior.
pollock_case <- function(area) {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  i <- match(area, c("North", "South"))
  stopifnot(!is.na(i))
  north <- i == 1
  stock <- paste0("dfo_pollock_bc_", tolower(area))
  id <- paste0(stock, "_2017")
  cnd <- subset(read.csv("database/candidates.csv"), candidate_unit_id == stock)
  stopifnot(nrow(cnd) == 1L, cnd$organization == "DFO",
            cnd$scientific_name == "Theragra chalcogramma",
            cnd$assessment_area == c("PMFC 5CDE", "PMFC 5AB and 3CD plus minor areas 12 and 20")[i],
            cnd$inventory_assessment_year == 2017, cnd$screening_status == "screened",
            is.na(cnd$matched_stock_id) || !nzchar(cnd$matched_stock_id) ||
              cnd$matched_stock_id == stock,
            cnd$detailed_source_url == "https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/40987395.pdf")
  cnd$matched_stock_id <- stock
  cnd$match_status <- "matched"
  cnd$import_status <- "partial"
  region <- cnd$assessment_area
  report <- cnd$detailed_source_url
  pdf <- "source_cache/shared/dfo_pollock_bc/40987395.pdf"
  stopifnot(as.character(openssl::sha256(readBin(pdf, "raw", file.size(pdf)))) ==
              "b382b1c5d8986aa1d6998acd0895a35b509f314d5b98310ebd6b42101ec4f629")
  pages <- suppressMessages(pdftools::pdf_text(pdf))
  stocks <- pacific_database_row("stocks", stock_id = stock, authority = "DFO",
    authority_stock_id = cnd$official_stock_id, scientific_name = cnd$scientific_name,
    common_name = cnd$stock_name, area = region, region = "British Columbia",
    ocean = "Northeast Pacific", notes = cnd$notes)
  assessments <- pacific_database_row("assessments", assessment_id = id, stock_id = stock,
    assessment_year = 2017L, terminal_year = 2016L, estimate_terminal_year = 2017L,
    assessment_type = "full_assessment", model_family = "iSCAM",
    model_version = paste("Delay-difference, Model Average Composite, BC", area),
    is_current = TRUE, is_applied = TRUE, assessment_url = report, data_url = cnd$inventory_url,
    assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
    notes = paste("November 2017 peer review, SAR 2018/020, Research Document 2021/004.",
      "Aggregate removals, relative indices and mean weights. No fitted age compositions.",
      "Composite summaries only. Native inputs and annual composite posterior unavailable."))

  input <- function(type, measure, basis, value, unit, ref, year, fleet = "", survey = "",
                    notes = "") {
    pacific_database_row("inputs", assessment_id = id, type = type, measure = measure,
      basis = basis, year = year, year_basis = "calendar_year", region = region,
      value = value, unit = unit, fleet = fleet, survey = survey, source_type = "official_table",
      source_reference = paste(report, ref), notes = notes)
  }
  rows <- function(page, size, years, table) {
    lines <- trimws(strsplit(pages[page], "\n", fixed = TRUE)[[1]])
    lines <- lines[seq.int(grep(paste0("Table ", table, "."), lines, fixed = TRUE)[1], length(lines))]
    fields <- strsplit(gsub(",", "", lines), "[[:space:]]+")
    fields <- fields[lengths(fields) == size & vapply(fields, function(z) z[1] %in% years, TRUE)]
    d <- matrix(suppressWarnings(as.numeric(unlist(fields))), ncol = size, byrow = TRUE)
    stopifnot(nrow(d) == length(years), all(d[, 1] == years))
    d
  }
  a <- rows(55, 9, 1967:1996, "A.7")
  removals <- rbind(a[, 1:3], a[1:20, 6:8])
  stopifnot(all(removals[, 1] == 1967:2016))
  catches <- input("catch", "catch_biomass", "biomass", removals[, i + 1],
    "t", paste("Table A.7,", area, "column"), year = removals[, 1], fleet = "Commercial trawl",
    notes = ifelse(removals[, 1] == 2016, "Same input as 2015. Table A.3 identifies incomplete 2016 removals.", ""))

  # The historical Goose Island Gully series is common to both assessments.
  surveys <- c("GIG Historical", if (north) c("HS Assemblage", "HS Synoptic", "WCHG Synoptic") else
               c("WCVI Synoptic", "QCS Synoptic"))
  pg <- if (north) c(62, 70, 80, 103) else c(62, 99, 86)
  tab <- if (north) c(4, 6, 9, 18) else c(4, 15, 12)
  years <- c(list(c(1967,1969,1971,1973,1976,1977,1984,1994)), if (north)
    list(c(1984,1987,1989,1991,1993,1995,1996,1998,2000,2002,2003),
         seq(2005, 2015, 2), c(2006:2008,2010,2012,2016)) else
    list(seq(2004, 2016, 2), c(2003,2004,2005,2007,2009,2011,2013,2015)))
  biomass <- do.call(rbind, lapply(seq_along(surveys), function(g) {
    table <- paste0("B.", tab[g])
    d <- rows(pg[g], 7, years[[g]], table)
    ref <- paste("Table", table)
    rbind(
      input("index", "total_biomass", "biomass", d[, 2], "t", ref,
            year = d[, 1], survey = surveys[g],
            notes = sprintf("Relative trawl biomass. Bootstrap bounds %g to %g t.", d[, 4], d[, 5])),
      input("index", "biomass_index_cv", "relative_scale", d[, 6], "ratio", ref,
            year = d[, 1], survey = surveys[g],
            notes = sprintf("Bootstrap CV. Analytic CV %g. Which CV was fitted is unconfirmed.", d[, 7]))
    )
  }))

  # Table B.4 ends in 1994. The GB Reed panels also show
  # the 1995 observation. The yellow circles with blue outlines identify
  # data, while the overlaid triangles are predictions. At 360 dpi the 1967
  # and 1995 x centres are 593 and 1461 in F.1, 635 and 1451 in F.24.
  # Read the centres from visible arcs where a triangle overlaps the circle.
  gig <- biomass[biomass$survey == "GIG Historical" & biomass$measure == "total_biomass", ]
  y_north <- c(950,909.5,870,796,607.5,805,879,877.5,925.5)
  y_south <- c(1278.5,1213.5,1150,1030.5,728,1044.5,1165,1161.5,1238)
  # Labelled ticks at 0 and 8 thousand tonnes, pixel rows from top of page.
  traces <- cbind((959 - y_north) * 8000 / (959 - 463),
                  (1292 - y_south) * 8000 / (1292 - 495))
  stopifnot(max(abs(traces[1:8, ] - gig$value)) < 15, abs(diff(traces[9, ])) < 10)
  last <- input("index", "total_biomass", "biomass", round(traces[9, i], -1), "t",
    c("p. 188, Fig. F.1, GB Reed observed circle", "p. 227, Fig. F.24, GB Reed observed circle")[i],
    year = 1995, survey = "GIG Historical",
    notes = "Relative trawl biomass. About 10-20 t reading precision. CV unavailable.")
  last$source_type <- "digitized"
  last$transformation <- "Linear 0-8 thousand tonne axis converted to tonnes, rounded to 10 t."
  biomass <- rbind(biomass, last)

  table <- c("C.15", "C.16")[i]
  d <- rows(142 + i, 11, 1996:2015, table)
  cpue <- input("index", "relative_biomass_index", "index_scale", d[, 9], "relative index",
    paste("Table", table, "combined index"), year = d[, 1], survey = "Bottom trawl CPUE",
    notes = sprintf("Delta-lognormal index. Bootstrap 95%% bounds %g to %g. Model CV 0.30.",
                    d[, 10], d[, 11]))

  table <- c("D.12", "D.13")[i]
  left <- if (north) c(1973,1974,1976:1981,1985,1997:2000) else
    c(1972,1973,1977:1979,1988:1994,1996,1997,2000,2001)
  w <- rows(166 + i, 12, left, table)
  wt <- rbind(w[, 1:6], w[!is.na(w[, 7]), 7:12])
  stopifnot(all(wt[, 1] == c(left, if (north) c(2003:2010,2012:2016) else 2002:2016)))
  weights <- input("weight", "mean_body_weight", "weight_per_fish", wt[, 6], "kg/fish",
    paste("Table", table, "adjusted GLM-standardized"), year = wt[, 1], fleet = "Commercial trawl",
    notes = sprintf("Unsorted catch. PMFC area adjustment. %d samples, %d fish. Model CV 0.15.",
                    wt[, 2], wt[, 3]))
  inputs <- rbind(catches, biomass, cpue, weights)
  stopifnot(all(is.finite(inputs$value)))

  assumption <- function(component, setting, value, ref, survey = "", notes = "") {
    pacific_database_row("assumptions", assessment_id = id, component = component,
      region = region, setting = setting, value = as.character(value),
      survey = survey, source_reference = paste(report, ref), notes = notes)
  }
  cases <- if (north) c("S00", "S03", "S10") else c("S00","S01","S03","S04","S06","S07")
  ref <- if (north) "F.2.3" else "F.3.3"
  assumptions <- rbind(
    assumption("population", "structure",
      "Both sexes, delay-difference. Unfished equilibrium in 1967. Annual observations to 2016.",
      "Sections 6-7, Table A.7, F.2.1 and F.3.1"),
    assumption("population", "composite",
      paste("Pool 1000 posterior draws each from", paste(cases, collapse = ", ")), ref),
    assumption("M", paste0("fixed_per_year_", cases),
               if (north) c(.3,.35,.3) else c(.3,.3,.25,.25,.35,.35), ref,
               notes = "Fixed across years and all recruited ages within each run."),
    assumption("F", paste0("knife_edge_age_", cases), if (north) rep(3,3) else rep(3:4,3), ref,
               notes = "Recruitment age also defines full selectivity and maturity."),
    assumption("recruitment", "model",
      "Predicted recruitment follows Beverton-Holt on biomass in t-k+1. Steepness estimated with beta prior mean 0.7, SD 0.15. Lognormal deviations with half-variance correction.",
      "Section 6.6 and equations E.23, E.26 and E.38-E.39"),
    assumption("recruitment", "log_sd", .6, "Table E.1 and F.2.1/F.3.1"),
    assumption("catch", "removals",
      "Total commercial biomass. Baranov catch and log residuals.", "E.24, E.34-E.35"),
    assumption("catch", "catch_log_sd", "unknown", "E.35"),
    assumption("q", "indices",
      if (north) "GIG and CPUE included in S00 and S03 only. All other surveys in every selected run." else
        "All three surveys and bottom trawl CPUE in all selected runs.", ref),
    assumption("q", "observation_error",
      "Log residuals, native survey CVs, no extra reweighting. Constant catchability by series.",
      "Section 7 and E.29-E.33", notes = "Overall observation SD 0.2."),
    assumption("q", "cpue_cv", .3, "Section 7", survey = "Bottom trawl CPUE"),
    assumption("biology", "mean_weight_cv", .15, "Section 7 and E.36-E.37"),
    assumption("biology", "growth", c("Eastern Gulf of Alaska", "Sea of Okhotsk")[i], "Section 6.3"),
    assumption("biology", "ford_walford",
      if (north) "k=3: alpha=0.347, rho=0.867, Wk=0.493 kg." else
        "k=3: alpha=0.144, rho=0.871, Wk=0.249 kg. k=4: alpha=0.153, rho=0.861, Wk=0.344 kg.",
      "Table D.9 and E.1"),
    assumption("biology", "spawning_biomass",
      "Beginning-year biomass of recruited males and females. All recruited fish assumed mature.",
      "Section 6.5 and F.1.1")
  )

  # Cross-check main text and appendix summaries of the same composite.
  lines <- function(pg) trimws(strsplit(pages[pg], "\n", fixed = TRUE)[[1]])
  quantiles <- function(label, type, measure, unit, note, year = NA_integer_) {
    read_row <- function(pg) {
      z <- lines(pg)
      z <- strsplit(z[startsWith(z, paste0(label, " "))], "[[:space:]]+")
      z <- z[lengths(z) == 4L]
      stopifnot(length(z) == 1L)
      as.numeric(gsub(",", "", z[[1]][2:4]))
    }
    y <- read_row(c(25,30)[i])
    stopifnot(all(is.finite(y)), all(diff(y) >= 0), identical(y, read_row(c(224,262)[i])))
    pacific_database_row("outputs", assessment_id = id, type = type, measure = measure,
      year = year, region = region, value = y[2], unit = unit, lwr = y[1], upr = y[3],
      source_type = "official_table", source_reference = paste(report,
        c("Tables 3 and F.6,", "Tables 5 and F.17,")[i], label),
      notes = paste("Composite posterior median, 5th and 95th percentiles.", note))
  }
  outputs <- rbind(
    quantiles("B2017", "biomass", "SSB", "t",
              "Beginning-year mature exploitable biomass of both sexes.", 2017),
    quantiles("u2016", "mortality", "harvest_rate", "proportion",
              "Catch divided by vulnerable biomass at midyear.", 2016),
    quantiles("Bmin", "management", "LRP", "t",
              "Historical low with subsequent recovery to average biomass."),
    quantiles("2Bmin", "management", "USR", "t", "Twice the historical limit in each draw.")
  )
  list(stocks = stocks, assessments = assessments, assumptions = assumptions,
       inputs = inputs, outputs = outputs, candidates = cnd)
}

import_pollock <- function(area) {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  source("data-raw/scripts/shared/candidate_register_io.R", local = TRUE)
  case <- pollock_case(area)
  path <- "database/candidates.csv"
  register <- read.csv(path)
  key <- case$candidates$candidate_id
  j <- which(register$candidate_id == key)
  stopifnot(length(j) == 1L, register$candidate_unit_id[j] == case$stocks$stock_id,
            !case$stocks$stock_id %in% read.csv("database/stocks.csv")$stock_id)
  do.call(append_pacific_case, case[1:5])
  replace_candidate_register_row(path, j, case$candidates, key)
}

# DFO Science Responses 2021/002 and 2024/003. Run once with --write
# after reviewing the extracted series. The latter updates only 3CD.
stock <- c("dfo_pacific_cod_5abcd", "dfo_pacific_cod_3cd")
id <- c("dfo_pacific_cod_5abcd_2020","dfo_pacific_cod_3cd_2023")
area <- c("5ABCD", "3CD")
year <- c(2020, 2023)
last <- c(2020, 2022)
status <- last + 1
url <- c("https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4096629x.pdf",
         "https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41231041.pdf")
stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "DFO",
  authority_stock_id = area, scientific_name = "Gadus macrocephalus", common_name = "Pacific cod",
  area = c("Hecate Strait and Queen Charlotte Sound", "West coast Vancouver Island"),
  region = "British Columbia", ocean = "Northeast Pacific",
  notes = c("5AB and 5CD assessed together.", "3CD only. Excludes Strait of Georgia."))
assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = year,
  terminal_year = last, estimate_terminal_year = status, assessment_type = "update",
  model_family = "Bayesian delay-difference", model_version = "Seven-scenario model average",
  is_current = TRUE, is_applied = TRUE, framework_year = 2018, assessment_url = url,
  framework_url = "https://waves-vagues.dfo-mpo.gc.ca/Library/40952290.pdf",
  data_url = url, model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = c("Science Response 2021/002. The 2023 update did not proceed for 5ABCD.",
            "Science Response 2024/003. Status update only, no new catch advice requested."))
cod <- function(i) {
  north <- i == 1
  f <- file.path("source_cache", stock[i], id[i], basename(url[i]))
  sha <- c("50a40577f57b9efba5a7451dd4c2b4c8a6bc126caffcf97532ead7bd664f1e8c",
           "9aa67defdd0e32a87b56b6061c4867dc37639b7530631880ff5019c236d6983f")
  stopifnot(digest::digest(readBin(f, "raw", file.size(f)), serialize = FALSE, algo = "sha256") == sha[i])
  lines <- strsplit(paste(pdftools::pdf_text(f), collapse = "\n"), "\n", fixed = TRUE)[[1]]
  ref <- function(table) paste(url[i], "Table", table, area[i])
  a <- data.frame(assessment_id = id[i], component = c("assessment", "biology", "index",
    "index", "recruitment", "mortality", "process", "process", "index"),
    fleet = NA, survey = NA, sex = NA, region = NA, season = NA,
    setting = c("scenarios", "commercial_weight", "commercial_CPUE", "synoptic_log_q_priors",
                "steepness_prior", "log_M_prior", "variance_ratio", "total_inverse_variance",
                "sensitivity_settings"),
    value = c("Combined posteriors from 1a, 2d, 2e, 3a, 5a, 6b and 7b",
      if (north) "Annual mean commercial weight" else "Samples through 2016, omit 2017, then survey GLM and interpolation",
      "Separate pre-1996 and post-1995 catchabilities",
      if (north) "QCS log(0.408), HS log(0.0654), SD 0.3" else "WCVI log(0.228), SD 0.3",
      "Beta(5.83333, 2.5)", "Normal(log(0.5), 0.1)", "0.059", "1.471",
      "Alternatives vary q mean or SD, M prior, recruitment age, observation error or mean-weight SD"),
    source_reference = paste(ref(if (north) 5 else 3), "and model averaging section"),
    notes = "Parameter settings refer to reference model 1a unless stated.")
  a <- rbind(a, transform(a[1, ], component = "biology", setting = "knife_edge_age_years",
    value = "2", source_reference = paste(assessments$framework_url[i], "section 7.7"),
    notes = "Reference maturity and selectivity. The 5a sensitivity uses age 3."))
  inp <- function(type, measure, basis, year, value, unit, table, fleet = NA, survey = NA,
                  notes = NA, sample_size = NA) {
    data.frame(assessment_id = id[i], type, measure, basis, fleet, survey, sex = NA,
      region = NA, season = NA, year, year_basis = if (type == "index") "calendar_year" else "model_year",
      age = NA, value, unit, sampling_time = NA, source_type = "official_table",
      source_reference = ref(table), transformation = NA, notes,
      observation_id = paste(id[i], ifelse(is.na(survey), fleet, survey), year, sep = ":"),
      length_bin = NA, length_bin_lower = NA, length_bin_upper = NA, sample_size,
      age_error = NA, partition = NA, weight_bin = NA)
  }
  # Parse the columns as printed. The rounded component totals need not add exactly.
  rows <- function(x) read.table(text = gsub(",", "", x), na.strings = "-")
  d <- rows(grep("^ *[12][0-9]{3} +[0-9,-]", lines[if (north) 622:697 else 495:567], value = TRUE))
  stopifnot(ncol(d) == 6, identical(d$V1, 1956:as.integer(last[i])),
            abs(sum(d$V6) - c(226950, 84627.3)[i]) < 0.01)
  catch <- function(j, measure, fleet) {
    keep <- !is.na(d[[j]])
    inp("catch", measure, "biomass", d$V1[keep], d[[j]][keep], "t", 2, fleet,
      notes = "April-March, starting year. Use combined total only once. Releases before 1996 uncertain.")
  }
  x <- rbind(catch(6, "catch_biomass", "Combined Canada and USA"),
             catch(2, "landings_biomass", "Canada"), catch(3, "discard_biomass", "Canada"),
             catch(4, "catch_biomass", "Canada"), catch(5, "catch_biomass", "USA"))
  if (north) x$notes[x$year == 2020] <- "2020 catch extrapolated from first two quarters. Splits unavailable."

  # Omit synoptic surveys displayed only for comparison in the other area.
  surveys <- if (north) c("OTHER HS MSA", "SYN HS", "SYN QCS") else "SYN WCVI"
  for (s in surveys) {
    pat <- paste0("^ *", s, " +[12][0-9]{3} +")
    z <- rows(sub(paste0("^ *", s, " +"), "", grep(pat, lines, value = TRUE)))
    stopifnot(ncol(z) == 7, all(z$V4 < z$V2 & z$V2 < z$V5), all(z$V7 <= z$V6))
    info <- sprintf("Swept-area estimate before q. Reported CI %s to %s t. %d positive sets.", z$V4, z$V5, z$V7)
    survey_value <- function(measure, basis, value, unit) {
      inp("index", measure, basis, z$V1, value, unit, if (north) 3 else 1,
          survey = s, notes = info, sample_size = z$V6)
    }
    x <- rbind(x, survey_value("relative_biomass_index", "biomass", z$V2, "t"),
               survey_value("biomass_index_cv", "relative_scale", z$V3, "ratio"))
  }
  if (!north) {
    # Appendix D Table 9 scenario 1a. 2017 explicitly missing.
    x <- rbind(x, inp("weight", "mean_body_weight", "weight_per_fish", c(2010:2016, 2018:2022),
      c(1.629,2.231,2.624,1.803,1.775,1.987,1.896,2.520,2.375,2.229,2.083,1.717),
      "kg/fish", 9, "Canada commercial",
      notes = c(rep("Commercial length samples.", 7),
                "Survey-based GLM.", rep("Interpolated in the source.", 2), rep("Survey-based GLM.", 2))))
  }
  # Tables 9 and 5. Preserve reported ratio posteriors rather than dividing medians.
  output <- function(type, measure, year, unit, values, table, scenario, notes, survey = NA) {
    data.frame(assessment_id = id[i], type, measure, fleet = NA, survey, sex = NA, region = NA,
      season = NA, year, age = NA, age_group = NA, value = values[,2], se = NA, lwr = values[,1],
      upr = values[,3], unit, source_type = "official_table", source_reference = ref(table),
      notes = paste("Posterior median with 95% credible interval.", notes), scenario)
  }
  stats <- if (north) c(11318,19634,40603, .013,.027,.049, 5662,9814,20881,
    21630,33409,59004, .085,.153,.278, 1.395,1.960,3.110, .385,.592,.887, .108,.174,.270) else
    c(4584,10451,35428, .005,.018,.042, 4443,8863,27213, 16430,28547,81114,
      .022,.064,.115, .773,1.161,1.695, .251,.361,.505, .194,.279,.413)
  out <- output(c("biomass", "mortality", rep("management", 6)),
    c("delay_difference_biomass", "fishing_mortality", "LRP", "USR", "LRR",
      "biomass_ratio_to_LRP", "biomass_ratio_to_USR", "F_ratio_to_LRR"),
    c(status[i], last[i], NA, NA, NA, status[i], status[i], last[i]),
    c("t", "per year", "t", "t", "per year", rep("ratio", 3)), matrix(stats, ncol = 3, byrow = TRUE),
    if (north) 9 else 5, "Model average", "B at start of fishing year. F in preceding fishing year.")
  # Reference case posterior columns only. q is specific to the named index.
  q <- if (north) c(surveys, "CPUE pre-1996", "CPUE post-1995") else
    c(surveys, "CPUE pre-1996", "CPUE post-1995", "NMFS Triennial")
  pars <- if (north) c(2316,2936,3792, .447,.736,.938, .279,.308,.343, .054,.069,.085,
    .039,.051,.067, .068,.088,.118, .002,.003,.004, .006,.008,.011) else
    c(1961,2801,4147, .430,.733,.943, .402,.437,.475, .042,.062,.090, .002,.002,.003,
      .001,.002,.003, .058,.084,.119)
  out <- rbind(out, output("parameter",
    c("R0", "steepness", "natural_mortality_average_parameter", rep("q", length(q))),
    NA, c("thousand fish", "ratio", "per year", ifelse(startsWith(q, "CPUE"), "CPUE per t", "ratio")),
    matrix(pars, ncol = 3, byrow = TRUE), if (north) 7 else 4, "Reference 1a",
    "Not model-averaged. Catchability is index-specific.", c(NA, NA, NA, q)))
  list(assumptions = a, inputs = x, outputs = out)
}
cases <- lapply(1:2, cod)
bind <- function(name) do.call(rbind, lapply(cases, "[[", name))
assumptions <- bind("assumptions")
inputs <- bind("inputs")
outputs <- bind("outputs")
tables <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
               inputs = inputs, outputs = outputs)
paths <- file.path("database", paste0(names(tables), ".csv"))
for (i in seq_along(paths)) {
  fields <- names(read.csv(text = readLines(paths[i], n = 1L)))
  stopifnot(setequal(fields, names(tables[[i]])))
  tables[[i]] <- tables[[i]][fields]
}
if ("--write" %in% commandArgs(TRUE)) {
  source("data-raw/scripts/shared/candidate_register_io.R")
  path <- "database/candidates.csv"
  register <- read.csv(path, na.strings = c("", "NA"))
  rows <- match(stock, register$candidate_unit_id)
  stopifnot(!anyNA(rows), all(register$import_status[rows] == "not_started"),
            !any(stock %in% read.csv(paths[1])$stock_id),
            !any(id %in% read.csv(paths[2])$assessment_id))
  for (i in seq_along(paths)) {
    write.table(tables[[i]], paths[i], append = TRUE, sep = ",", na = "",
                qmethod = "double", row.names = FALSE, col.names = FALSE)
  }
  for (i in seq_along(rows)) {
    d <- register[rows[i], ]
    d$match_status <- "matched"
    d$matched_stock_id <- stock[i]
    d$import_status <- "partial"
    replace_candidate_register_row(path, rows[i], d, d$candidate_id)
  }
}

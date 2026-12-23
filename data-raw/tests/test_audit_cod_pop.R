# Rscript data-raw/tests/test_audit_cod_pop.R
# Requires pdftools and the cached NEFSC and AFSC sources.
cod_pop_ids <- c("nefsc_cod_georges_bank_2024", "nefsc_gom_cod_2021_m02", "noaa_goa_pop_2023")

audit_cod_pop <- function(id, db) {
  records <- function(tab) {
    x <- as.data.frame(db[[tab]])
    x[x$assessment_id == id, , drop = FALSE]
  }
  u <- records("inputs")
  o <- records("outputs")
  a <- records("assumptions")
  base <- file.path("source_cache", records("assessments")$stock_id, id)
  pages <- function(f) {
    lapply(strsplit(pdftools::pdf_text(file.path(base, f)), "\n"),
           function(x) gsub("[[:space:]]+", " ", trimws(x)))
  }
  parse <- function(x) scan(text = x, quiet = TRUE)
  # Match the complete selected series even if the database rows are reordered.
  check <- function(data, ref, years = NA, ages = NA, field = "value", tol = 1e-7) {
    actual <- paste(data$year, data$age)
    keys <- paste(years, ages)
    v <- data[[field]][match(keys, actual)]
    stopifnot(length(ref) > 0, length(keys) == length(ref), length(keys) == length(actual), !anyDuplicated(keys),
              all(is.finite(ref)), all(is.finite(v)), all(abs(v - ref) <= tol))
  }
  surface <- function(data, mat, years, ages) {
    check(data, as.vector(mat), rep(years, times = length(ages)), rep(ages, each = length(years)))
  }
  if (id %in% cod_pop_ids[1:2]) {
    gb <- id == cod_pop_ids[1]
    if (!gb) base <- file.path(base, "archive_extract")
    report <- if (gb) "2024_COD_GB_Report.pdf" else "2021_COD_GOM_ASSESSMENT_v3.pdf"
    text <- pages(report)[[2]]
    years <- if (gb) 2014:2023 else 2012:2019
    stopifnot(paste(years, collapse = " ") %in% text)
    line <- function(label) parse(gsub(",", "", sub(label, "", grep(label, text, value = TRUE)[1])))
    if (gb) {
      check(subset(u, type == "catch"), line("^Combined total catch [(]US and Canada[)] "), years)
      slide <- pages("2024_COD_GB_Presentation.pdf")[[3]]
      stopifnot(any(grepl("M = 0.29", slide, fixed = TRUE)), any(grepl("M=0.29", a$value, fixed = TRUE)))
      background <- paste(pages("2024_COD_GB_Background.pdf")[[2]], collapse = " ")
      stopifnot(grepl("final MT model (MT run 4)", background, fixed = TRUE),
                grepl("2DAR1", background), grepl("turned off the lognormal adjustment", background),
                any(a$setting == "official_run" & grepl("run 4", a$value)),
                any(a$setting == "process" & grepl("2DAR1", a$value)))
      check(subset(u, type == "M"), rep(.29, 9), NA, 1:9)
      env <- new.env()
      load(file.path(base, "stock_assessment_data_664c4237.rda"), envir = env)
      hist <- subset(env$stock_assessment_data, assessment_id == 13596)
      measures <- c(Abundance = "SSB", Recruitment = "recruitment", Fmort = "fishing_mortality_at_age")
      for (nm in names(measures)) {
        x <- subset(hist, metric == nm)
        stopifnot(setequal(x$year, 1978:2023))
        check(subset(o, measure == measures[nm]), x$value, x$year,
              switch(nm, Abundance = NA, Recruitment = 1, Fmort = 9))
      }
      o <- subset(o, year %in% years)
    } else {
      stopifnot("Model Results (M=0.2)" %in% text)
      text <- head(text, match("Model Results (M-ramp)", text) - 1)
      # Only Table 1 values are numerical. Earlier years come from the M02 figures.
      o <- subset(o, source_type == "official_table")
      config <- pages("2021_COD_GOM_M02MODEL_SUPPLEMENT.pdf")[[1]]
      stopifnot(any(grepl("M=0.2", config, fixed = TRUE)), any(grepl("CV = 0.05", config, fixed = TRUE)),
                any(a$setting == "observation_cv" & a$value == "0.05"), all(u$age %in% 1:9),
                any(a$setting == "selected_model" & a$value == "M=0.2 model (M02)"),
                any(a$setting == "selectivity_blocks" & a$value == "1982-1988; 1989-2004; 2005-2019"),
                grepl("1982-1988, 1989-2004, 2005-2019", paste(config, collapse = " ")))
      check(subset(u, type == "M"), rep(.2, 9), NA, 1:9)
      supplement <- pages("2021_COD_GOM_DATA_SUPPLEMENT.pdf")
      # Tables 2.6, 2.7 and 8.1-8.3 all print an extra age-0 column.
      matrices <- list(subset(u, survey == "NEFSC spring"), subset(u, survey == "NEFSC fall"),
                       subset(u, type == "catch"), subset(u, type == "catch_weight"), subset(u, type == "weight"))
      for (j in 1:5) {
        lines <- unlist(supplement[c(25,27,126,128,130)[j] + 0:1])
        stopifnot("Year Age0 Age1 Age2 Age3 Age4 Age5 Age6 Age7 Age8 Age9+" %in% lines)
        mat <- t(vapply(grep("^(19|20)[0-9]{2} ", lines, value = TRUE), parse, numeric(11)))
        mat <- mat[mat[,1] %in% 1982:2019, ]
        stopifnot(setequal(mat[,1], 1982:2019))
        surface(matrices[[j]], mat[,3:11], mat[,1], 1:9)
      }
    }
    check(subset(o, measure == "SSB"), line("^Spawning Stock Biomass "), years)
    check(subset(o, measure == "recruitment"), line("^Recruits (age1 )?"), years, 1)
    check(subset(o, measure == "fishing_mortality_at_age"), line("^FF ull "), years, if (gb) 9 else NA)
    return(invisible(TRUE))
  }
  stopifnot(id == cod_pop_ids[3])
  path <- file.path(base, "model_files")
  lines <- function(f) trimws(readLines(file.path(path, f), warn = FALSE))
  d <- lines("goa_pop_2023.dat")
  ctl <- lines("goa_pop_2023.ctl")
  for (nm in c("model_name", "data_file", "mprior", "ph_m")) {
    value <- sub(" .*", "", ctl[endsWith(ctl, paste("#", nm))])
    stopifnot(length(value) == 1, identical(a$value[a$setting == nm], value))
  }
  yy <- 1961:2023
  ag <- 2:29
  stopifnot(identical(as.numeric(d[c(20,22,24,26,28,30)]), c(1961,2023,2,24,28,30)))
  check(subset(u, type == "catch" & measure == "total_biomass"), parse(d[47]), yy)
  survey <- parse(d[65])
  check(subset(u, type == "index" & measure == "total_biomass"), parse(d[67]), survey)
  check(subset(u, measure == "index_sd"), parse(d[69]), survey)
  check(subset(u, type == "weight" & is.na(survey)), parse(d[40]), NA, ag)
  for (nm in c("fisherywaa", "survey_waa")) {
    data <- if (nm == "fisherywaa") subset(u, type == "catch_weight") else
      subset(u, type == "weight" & !is.na(survey))
    check(data, read.csv(file.path(path, "2023/data/output", paste0(nm, ".csv")))$x, NA, ag)
  }
  for (j in 1:4) {
    years <- parse(d[c(100,134,165,202)[j]])
    bins <- if (j <= 2) 2:25 else parse(d[36])
    tag <- if (j <= 2) "proportion_at_age" else "proportion_at_length"
    target <- subset(u, type == c("catch", "index")[(j-1) %% 2 + 1] & measure == tag)
    if (j > 2) target$age <- as.numeric(target$length_bin)
    mat <- t(vapply(d[c(107,141,172,209)[j] + seq_along(years)], parse, numeric(length(bins))))
    surface(target, mat, years, bins)
  }
  mat <- grep("^[0-9-]", lines("MAT.DAT"), value = TRUE)
  for (j in 1:4) {
    source <- if (j <= 2) "Lunsford" else "Conrath"
    tag <- if (j %% 2 == 1) "maturity_sample_size" else "mature_sample_count"
    v <- parse(mat[2+j])
    check(subset(u, observation_id == source & measure == tag), v[v >= 0], NA, parse(mat[2])[v >= 0])
  }

  # Compare to the fitted ADMB report and parameters independently of the processed CSVs.
  fit <- subset(o, is.na(scenario) & (year <= 2023 | is.na(year)))
  r <- lines("model_20_1.rep")
  par <- lines("model_20_1.par")
  param <- function(nm) exp(parse(par[match(paste0("# ", nm, ":"), par)+1]))
  vector_at <- function(i) parse(sub("^[^ ]+ ", "", r[i]))
  i <- grep("^Numbers ", r)
  n <- t(vapply(r[i+seq_along(yy)], parse, numeric(29)))
  stopifnot(all(n[,1] == yy), all(vector_at(i) == ag))
  surface(subset(fit, measure == "numbers_at_age"), n[,-1], yy, ag)
  check(subset(fit, measure == "total_abundance"), rowSums(n[,-1]), yy)
  check(subset(fit, measure == "q"), param("log_q_srv1"))
  surface(subset(fit, measure == "natural_mortality_at_age"), rep(param("logm"), length(yy)*28), yy, ag)
  maturity <- vector_at(grep("^Maturity ", r))
  surface(subset(fit, measure == "maturity_at_age"), rep(maturity, each = length(yy)), yy, ag)
  # Model_20_1.tpl applies the first block from styr, despite the .rep label beginning in 1967.
  sel <- t(vapply(grep("^Fishery_Selectivity_", r), vector_at, numeric(28)))
  f <- vector_at(grep("^Fully_selected_F ", r))
  surface(subset(fit, measure == "fishing_mortality_at_age"), f * sel[findInterval(yy, c(1961,1977,1996,2007)), ], yy, ag)
  check(subset(fit, measure == "SSB"), vector_at(grep("^SpBiom ", r)), yy)
  check(subset(fit, type == "biomass" & measure == "total_biomass"), vector_at(grep("^Tot_biom ", r)), yy)
  check(subset(fit, measure == "recruitment"), vector_at(grep("^Recruitment ", r)), yy, 2)
  check(subset(fit, type == "catch"), vector_at(grep("^Pred_Catch ", r)), yy)
  check(subset(fit, type == "index"), vector_at(match("Bottom Trawl Survey Biomass", r)+2), survey)

  # Management forecasts are from the executive summary, distinct from .rep projections.
  exec <- read.csv(file.path(path, "processed/exec_summ.csv"))
  proj <- subset(o, is.na(scenario) & year > 2023)
  check(subset(proj, measure == "SSB"), exec$ssb_proj, exec$year)
  check(subset(proj, measure == "total_biomass"), exec$tb_proj, exec$year)
  post <- subset(o, scenario == "MCMC posterior median; Table 9.8")
  page <- pages("GOA_Pacific_Ocean_Perch_2023_SAFE.pdf")[[30]]
  stopifnot(any(startsWith(page, "Table 9.8.")), nrow(post) == 254,
            all(grepl("Table 9.8, p. 30;", post$source_reference, fixed = TRUE)))
  x <- grep("^(19|20)[0-9]{2} ", page, value = TRUE)
  x <- lapply(gsub("[(),]", "", x), parse)
  stopifnot(length(x) == 64, length(x[[64]]) == 7)
  x[[64]] <- c(2024, rep(NA, 6), x[[64]][-1])
  x <- do.call(rbind, x)
  for (j in 1:4) {
    nm <- c("apical_F", "recruitment", "SSB", "total_biomass")[j]
    z <- if (j <= 2) x[1:63, ] else x
    for (k in 1:3) check(subset(post, measure == nm), z[,1+(j-1)*3+k] * if (j <= 2) 1 else 1000,
                         z[,1], if (j == 2) 2 else NA, c("value", "lwr", "upr")[k])
  }
  invisible(TRUE)
}

if (sys.nframe() == 0L) {
  source("R/stream_tables.R")
  source("R/read_database.R")
  tables <- c("assessments", "inputs", "assumptions", "outputs")
  local <- .saio_local_tables("database")
  db <- setNames(lapply(tables, function(tab) local$read(tab, cod_pop_ids, "assessment_id")), tables)
  for (id in cod_pop_ids) {
    audit_cod_pop(id, db)
    message(id, " passed")
  }
}

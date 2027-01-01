# Rscript data-raw/tests/test_audit_alaska_gadids.R
# Direct checks against the five production sources. No model fitting.
gadid_ids <- c("afsc_cod_ai_2024", "afsc_cod_ebs_2024", "afsc_cod_goa_2026",
  "afsc_pollock_ebs_2024", "afsc_pollock_goa_2024")

audit_gadid <- function(id, db) {
  path <- function(...) file.path("source_cache", sub("_[0-9]{4}$", "", id), id, ...)
  lines <- function(...) trimws(readLines(path(...), warn = FALSE))
  pdf <- function(file) trimws(unlist(strsplit(pdftools::pdf_text(path(file)), "\n")))
  # Select exactly the requested calendar years after a named report caption.
  report <- function(caption, years) {
    start <- which(startsWith(text, caption))
    stopifnot(length(start) == 1L)
    z <- grep("^(19|20)[0-9]{2} +", text[start:length(text)], value = TRUE)
    z <- head(z[substr(z, 1, 4) %in% years], length(years))
    stopifnot(identical(as.integer(substr(z, 1, 4)), as.integer(years)))
    cols <- max(lengths(strsplit(z, " +")))
    read.table(text = gsub(",", "", z), fill = TRUE, na.strings = "-",
      col.names = paste0("V", seq_len(cols)))
  }
  inputs <- as.data.frame(db$inputs)
  outputs <- as.data.frame(db$outputs)
  a <- as.data.frame(db$assumptions)
  counts <- c(inputs = 0L, assumptions = 0L, outputs = 0L)
  setting <- function(name, pattern, component = NULL) {
    keep <- a$setting == name
    if (!is.null(component)) keep <- keep & a$component == component
    v <- chartr("\u2013", "-", a$value[keep])
    stopifnot(length(v) == 1, grepl(pattern, v))
    counts[["assumptions"]] <<- counts[["assumptions"]] + 1L
  }
  selected <- function(x, type, measure, label = NA_character_) {
    x[x$type == type & x$measure == measure &
      if (is.na(label)) is.na(x$survey) & is.na(x$fleet) else
        x$survey %in% label | x$fleet %in% label, , drop = FALSE]
  }
  equal <- function(x, years, values, ages = NA_integer_) {
    stopifnot(length(values) == length(years) * length(ages))
    keys <- paste(rep(years, length(ages)), rep(ages, each = length(years)))
    m <- match(keys, paste(x$year, x$age))
    expected <- as.numeric(values)
    if (anyNA(m) || anyDuplicated(m) || nrow(x) != length(m) ||
        any(!is.finite(x$value)) || any(!is.finite(expected)) ||
        any(abs(x$value[m] - expected) > 1e-10 * pmax(1, abs(expected)))) {
      stop(id, " mismatch in ", x$type[1], "/", x$measure[1], ", ", nrow(x),
        " records vs ", length(keys), " source cells")
    }
    tab <- if ("basis" %in% names(x)) "inputs" else "outputs"
    counts[[tab]] <<- counts[[tab]] + length(keys)
  }
  series <- function(type, measure, values, age = NA_integer_) {
    equal(selected(outputs, type, measure), yr, values, age)
  }
  array_in <- function(type, measure, years, values, ages = NA_integer_, label = NA_character_) {
    equal(selected(inputs, type, measure, label), years, values, ages)
  }
  nums <- function(z) scan(text = z, quiet = TRUE, comment.char = "#")
  mat <- function(z) as.matrix(read.table(text = z))

  if (id == "afsc_cod_ai_2024") {
    # Public September SS files predate the final November 24.1 run.
    text <- pdf("AIpcod_SAFE_2024.pdf")
    yr <- 1991:2024
    setting("official_model", "24[.]1.*1991-2024.*0-13[+]")
    setting("process", "Fixed [.]417 before2016.*[.]5703 SD [.]0371", "M")
    setting("process", "final rounded [.]87", "q")
    stopifnot(any(grepl("M = 0.417 from the beginning of the time series through 2015", text, fixed = TRUE)),
      any(grepl("BLK2repl_2016 +0.5703 +0.0371", text)),
      any(grepl("calculated catchability for Model 24.1 was 0.87", text, fixed = TRUE)))
    # Table 2A.6 is partial in 2024. The common modeled catch is in 2A.24.
    catch <- report("Table 2A.6:", yr)$V5
    last <- report("Table 2A.24:", 2024)
    stopifnot(tail(catch, 1) == 3570, all(last[-1] == 4676))
    array_in("catch", "total_biomass", yr, c(head(catch, -1), last$V2), label = "Combined_fishery")
    index <- report("Table 2A.14:", yr)
    survey <- index[is.finite(index$V2), ]
    array_in("index", "total_biomass", survey$V1, survey$V2, label = "AI_bottom_trawl")
    array_in("index", "index_sd", survey$V1, survey$V3, label = "AI_bottom_trawl")
    array_in("M", "natural_mortality_at_age", 1991:2015, rep(0.417, 350), 0:13)
    equal(selected(outputs, "mortality", "natural_mortality_at_age"), 2016:2024, rep(0.5703, 126), 0:13)
    equal(selected(outputs, "catchability", "q", "AI_bottom_trawl"), NA_integer_, 0.87)
    series("biomass", "total_biomass", report("Table 2A.18:", yr)$V2)
    series("biomass", "SSB", report("Table 2A.19:", yr)$V2)
    levels <- report("Table 2A.20:", yr)
    series("recruitment", "recruitment", levels$V2, 0)
    rec <- selected(outputs, "recruitment", "recruitment")
    rec <- rec[match(yr, rec$year), ]
    stopifnot(all(rec$lwr == levels$V3), all(rec$upr == levels$V4),
      all(rec$unit == "thousand fish"), all(is.na(rec$se)),
      all(rec$value[rec$year >= 2022] == 76193))

    # Compare all printed labels and four-decimal values, including the
    # initial ages and growth parameters outside the annual deviation series.
    first <- which(startsWith(text, "Table 2A.21:"))
    last <- which(startsWith(text, "Table 2A.22:"))
    stopifnot(length(first) == 1L, length(last) == 1L, last > first)
    table <- text[first:last]
    params <- read.csv(file.path("data-raw/provenance", id,
      "transcriptions/table_2a_21.csv"), colClasses = "character")
    stopifnot(nrow(params) == 55L, !anyDuplicated(params$Parameter),
      all(paste(params$Parameter, params$Value, params$StDev) %in% gsub(" +", " ", table)))
    main <- grep("^Main_RecrDev_", table, value = TRUE)
    values <- read.table(text = main)
    stopifnot(identical(values$V1, paste0("Main_RecrDev_", 1991:2021)),
      all(values$V2[c(1, 13, 31)] == c(-0.0431, -0.0608, -0.1070)),
      all(values$V3[c(1, 13, 31)] == c(0.2529, 0.2443, 0.4030)))
    dev <- selected(outputs, "parameter", "recruitment_deviation")
    equal(dev, 1991:2021, values$V2, 0)
    dev <- dev[match(1991:2021, dev$year), ]
    stopifnot(all(dev$unit == "log scale"), all(dev$source_type == "official_table"),
      all(dev$sex == "combined"), all(dev$region == "Aleutian Islands"),
      all(is.na(dev$se)), all(is.na(dev$lwr)), all(is.na(dev$upr)),
      all(mapply(function(line, note) grepl(line, note, fixed = TRUE),
        sprintf("StDev = %.4f", values$V3), dev$notes)))
    setting("process", "sigmaR = 0[.]8", "recruitment")
    stopifnot(any(grepl("sigmaR, was tuned prior to Francis weighting", text, fixed = TRUE)),
      any(grepl("The value used in Models 24.0, 24.1 and 24.1a was 0.8.", text, fixed = TRUE)))
  }

  if (id %in% gadid_ids[2:3]) {
    ebs <- id == "afsc_cod_ebs_2024"
    if (ebs) {
      archive <- path("APPENDIX_2.3_2024_MODELS.zip")
      file <- function(name) trimws(readLines(unz(archive, paste0("Model_24.1/", name))))
      dat <- file("BSPcod24_OCT_5cm_NB.dat")
      ctl <- file("Model_24.1.ctl")
      setting("official_model", "24[.]1.*1977-2024.*0-20[+]")
      mortality <- nums(grep("NatM_uniform_Fem_GP_1$", ctl, value = TRUE))
      stopifnot(mortality[3] == 0.3866, mortality[7] == -2)
      setting("process", "fixed [.]3866.*phase -2", "M")
      setting("estimate_convention", "Worksheet SSB is combined mature")
      array_in("M", "natural_mortality_at_age", NA_integer_, rep(0.3866, 21), 0:20)
      labels <- c("Fishery", "VAST_survey")
    } else {
      dat <- lines("accepted_model", "GOAPcod2025Dec08.dat")
      ctl <- lines("accepted_model", "Model24_0.ctl")
      setting("accepted_model", "Model 24[.]0.*2026")
      setting("modeled_years", "^1977-2025$")
      setting("recruitment_age", "^0$")
      setting("spawning_time", "^0$")
      setting("ages", "^0-10; plus group 10[+]$")
      setting("stock_recruit_steepness", "^1$")
      setting("recruitment_sigma", "^0[.]44$")
      stopifnot(nums(grep("SR_BH_steep$", ctl, value = TRUE))[3] == 1,
        nums(grep("SR_sigmaR$", ctl, value = TRUE))[3] == 0.44)
      labels <- c("Trawl fishery", "Longline and jig fishery", "Pot fishery",
        "NMFS bottom-trawl survey", "NMFS longline survey")
      env <- mat(dat[1492:1537])
      array_in("covariate", "environmental_covariate", env[, 1], env[, 3], label = labels[5])
    }
    yr <- nums(dat[5]):nums(dat[6])
    stopifnot(nums(dat[10]) == 1, nums(dat[12]) == if (ebs) 20 else 10)
    catch <- mat(dat[if (ebs) 21:69 else 26:175])
    index <- mat(dat[if (ebs) 81:123 else 192:301])
    for (k in seq_along(labels)) {
      if (k %in% unique(catch[, 3])) {
        z <- catch[catch[, 1] > 0 & catch[, 3] == k, ]
        array_in("catch", "total_biomass", z[, 1], z[, 4], label = labels[k])
      } else {
        z <- index[index[, 3] == k, ]
        array_in("index", "total_numbers", z[, 1], z[, 4], label = labels[k])
        array_in("index", "log_index_sd", z[, 1], z[, 5], label = labels[k])
      }
    }
    # Retain negative fleet IDs as inactive EBS observations. GOA records
    # include only enabled rows. Check original row, age/length, fleet and N.
    for (kind in c("age", "length")) {
      is_age <- kind == "age"
      if (is_age) {
        comp <- mat(dat[if (ebs) 267:1256 else 545:1467])
        bins <- nums(dat[if (ebs) 246 else 523])
        x <- inputs[inputs$measure %in% c("proportion_at_age", "conditional_proportion_at_age"), ]
        bin <- x$age
        size <- 9
      } else {
        comp <- mat(dat[if (ebs) 152:241 else 337:518])
        bins <- nums(dat[if (ebs) 149 else 333])
        x <- inputs[inputs$measure == "proportion_at_length", ]
        bin <- as.numeric(x$length_bin)
        size <- 6
      }
      row <- as.integer(sub("^(age|length)[:_]", "", x$observation_id))
      k <- cbind(row, size + match(bin, bins))
      active <- comp[, 3] > 0
      stopifnot(!anyNA(k), !anyDuplicated(k, MARGIN = 1),
        nrow(x) == sum(ebs | active) * length(bins),
        all(x$year == comp[row, 1]), all(x$sample_size == comp[row, size]),
        all(ifelse(is.na(x$fleet), x$survey, x$fleet) == labels[abs(comp[row, 3])]),
        all(x$value == comp[k]))
      if (is_age) stopifnot(all(x$length_bin_lower == comp[row, 7]),
        all(x$length_bin_upper == comp[row, 8]))
      if (ebs) stopifnot(all(grepl("^Active", x$notes) == active[row])) else stopifnot(all(active[row]))
      counts[["inputs"]] <- counts[["inputs"]] + nrow(x)
    }
    if (ebs) {
      sheet <- function(name) readxl::read_excel(path("Appendix_2.4_Data_and_results.xlsx"),
        sheet = paste0("M24.1_", name))
      ages <- 0:20
      state <- sheet("NAGE")
      surface <- function(v) as.matrix(v[match(yr, v$Yr), as.character(ages)])
      series("population", "numbers_at_age", surface(state[state[["Beg/Mid"]] == "B", ]), ages)
      series("population", "numbers_at_age_midyear", surface(state[state[["Beg/Mid"]] == "M", ]), ages)
      series("biology", "weight_at_age", surface(sheet("WTATAGE")), ages)
      result <- sheet("RESULTS")
      series("biomass", "combined_mature_biomass", result$MEAN[match(paste0("SSB_", yr), result$LABEL)])
      series("recruitment", "recruitment", result$MEAN[match(paste0("Recr_", yr), result$LABEL)], 0)
      text <- pdf("EBSpcod_SAFE_2024.pdf")
      b <- report("Table 2.26.", 1978:2002)
      equal(selected(outputs, "biomass", "SSB"), 1978:2024, c(b$V3, b$V9[1:22]))
    } else {
      text <- pdf("2026_GOA_pcod_assessment.pdf")
      b <- report("Table 2.7.", yr)
      series("biomass", "SSB", b$V5)
      series("biomass", "total_biomass", b$V7)
      series("recruitment", "recruitment", report("Table 2.8.", yr)$V4, 0)
      series("mortality", "apical_F", report("Table 2.9.", yr)$V2)
      # Use the cached run reconstruction only for state surfaces.
      sso <- lines("model24_0_native_report_reconstruction", "Report.sso")
      block <- function(header, pattern) {
        start <- which(startsWith(sso, header))
        end <- min(which(!nzchar(sso) & seq_along(sso) > start))
        read.table(text = grep(pattern, sso[start:end], value = TRUE))
      }
      s <- block("NUMBERS_AT_AGE report:", " B +TIME ")
      equal(selected(outputs, "population", "numbers_at_age"), s$V8, as.matrix(s[13:23]), 0:10)
      f <- block("F_AT_AGE report:", " TIME ")
      for (k in 1:3) {
        z <- f[f$V2 == k, ]
        equal(selected(outputs, "mortality", "fishing_mortality_at_age",
          c("FshTrawl", "FshLL", "FshPot")[k]), z$V5, as.matrix(z[8:18]), 0:10)
      }
    }
  }

  if (id %in% gadid_ids[4:5]) {
    ebs <- id == "afsc_pollock_ebs_2024"
    dat <- lines(if (ebs) "pm_24.dat" else "data_2024_pk24_12.txt")
    if (ebs) {
      yr <- nums(dat[2]):nums(dat[8])
      ages <- nums(dat[10]):nums(dat[12])
      ctl <- lines("control.dat")
      stopifnot(ctl[21] == "#natmort_in", nums(ctl[106]) < 0)
      m <- as.numeric(ctl[22:36])
      setting("supplied_vector", "0[.]9 at age 1; 0[.]45 at age 2; 0[.]3 at ages 3-15")
      array_in("maturity", "maturity_at_age", yr[1], nums(dat[14]), ages)
      array_in("weight", "weight_at_age", yr, mat(dat[81:141]), ages)
      array_in("covariate", "environmental_covariate", nums(dat[194]), nums(dat[409]),
        label = "NMFS bottom-trawl VAST")
      surveys <- c("Historical fishery CPUE", "Acoustic vessels of opportunity",
        "NMFS bottom-trawl VAST", "NMFS acoustic-trawl")
      dates <- c(149, 157, 194, 196)
      obs <- c(151, 159, 271, 385)
      sd <- c(153, 161, 273, 387)
      weights <- c(NA, 163, 275, 389)
      text <- lines("2024_SAFE_text.txt")
      numbers <- report("Table 24:", yr)
      summary <- report("Table 26:", yr)
      series("population", "numbers_at_age", as.matrix(numbers[-1]), 1:10)
      series("biomass", "SSB", summary$V2)
      series("biomass", "biomass_by_age_group", summary$V6)
      series("recruitment", "recruitment", summary$V4)
    } else {
      yr <- seq.int(nums(dat[9])[1], nums(dat[9])[2])
      ages <- seq.int(nums(dat[11])[1], nums(dat[11])[2])
      cpp <- lines("data_2024_goa_pk.cpp")
      stopifnot(any(grepl("exp(-0.21*Z(i,j))*wt_spawn(i,j)*0.5", cpp, fixed = TRUE)))
      setting("spawning_time", "^0[.]21$")
      code <- paste(grep("^M[(][05][)]=", cpp, value = TRUE), collapse = " ")
      m <- as.numeric(sub(".*=", "", strsplit(code, "; *")[[1]]))
      array_in("maturity", "maturity_at_age", NA_integer_, nums(dat[731]), ages)
      array_in("weight", "weight_at_age", yr, mat(dat[374:428]), ages)
      array_in("weight", "spawning_weight_at_age", yr, mat(dat[254:308]), ages)
      array_in("covariate", "environmental_covariate", nums(dat[743]), nums(dat[746]),
        label = "Shelikof winter acoustic")
      surveys <- c("Shelikof winter acoustic", "NMFS bottom trawl",
        "ADF&G crab/groundfish trawl", "Summer acoustic")
      dates <- c(164, 313, 433, 587)
      obs <- c(166, 315, 435, 589)
      sd <- c(169, 317, 438, 592)
      weights <- c(254, 374, 506, 629)
      text <- pdf("2024_GOA_pollock_SAFE_final.pdf")
      numbers <- report("Table 1.22.", yr)
      summary <- report("Table 1.24.", yr)
      series("population", "numbers_at_age", as.matrix(numbers[-1]), ages)
      series("biomass", "SSB", summary$V6)
      series("recruitment", "recruitment", summary$V2, 1)
    }
    setting("modeled_years", paste(range(yr), collapse = "-"))
    setting("ages", paste(range(ages), collapse = "-"))
    setting("recruitment_age", "^1$")
    array_in("M", "natural_mortality_at_age", NA_integer_, m, ages)
    array_in("catch", "total_biomass", yr, nums(dat[if (ebs) 143 else 18]), label = "Combined fishery")
    array_in("catch_weight", "weight_at_age", yr, mat(dat[if (ebs) 19:79 else 105:159]),
      ages, "Combined fishery")
    for (i in seq_along(surveys)) {
      y <- nums(dat[dates[i]])
      array_in("index", "total_biomass", y, nums(dat[obs[i]]), label = surveys[i])
      array_in("index", if (ebs) "index_sd" else "log_index_sd", y, nums(dat[sd[i]]),
        label = surveys[i])
      if (is.na(weights[i])) next
      wyears <- if (ebs) y else yr
      w <- mat(dat[weights[i] + seq_along(wyears) - 1L])
      array_in("weight", "weight_at_age", wyears, w, ages, surveys[i])
    }
  }
  counts
}

if (sys.nframe() == 0L) {
  source("R/stream_tables.R")
  source("R/read_database.R")
  local <- .saio_local_tables("database")
  tabs <- c("inputs", "assumptions", "outputs")
  all_rows <- setNames(lapply(tabs, function(tab) local$read(tab, gadid_ids, "assessment_id")), tabs)
  for (id in gadid_ids) {
    db <- lapply(all_rows, function(x) x[x$assessment_id == id, ])
    counts <- audit_gadid(id, db)
    cat(id, paste(counts, names(counts), collapse = ", "), "checked\n")
  }
}

# Verified common Base input observations. No component-specific posterior
# estimates or weights are pooled. All line numbers refer to the pinned files.
yellowmouth_base_inputs <- function(inputs, assumptions, assessments, bars) {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  id <- "dfo_yellowmouth_2021"
  rev <- "85639c2f124265aaddb198c17f2978c24f512d2e"
  url <- paste0("https://github.com/pbs-software/pbs-synth/tree/", rev, "/models/input/2021/YMR/CST/Base")
  man <- utils::read.csv("data-raw/provenance/dfo_yellowmouth/sources.csv", stringsAsFactors = FALSE)
  man <- man[startsWith(man$file, "native/"), ]
  stopifnot(nrow(man) == 21L, all(man$revision == rev), !anyDuplicated(man$file))
  files <- file.path("source_cache/dfo_yellowmouth", id, man$file)
  sha <- function(f) digest::digest(readBin(f, "raw", file.size(f)), algo = "sha256", serialize = FALSE)
  stopifnot(all(file.size(files) == man$bytes), all(vapply(files, sha, "") == tolower(man$sha256)))
  read_file <- function(f) readLines(files[match(paste0("native/", f), man$file)], warn = FALSE)
  runs <- c(77L, 71L, 75L, 72L, 76L)
  M <- c(.04, .045, .05, .055, .06)
  meta <- read_file("00ReadMe.txt")
  stopifnot(all(vapply(seq_along(runs), function(i)
    any(grepl(sprintf("B%d: Run%d (M=%s)", i, runs[i], M[i]), meta, fixed = TRUE)), logical(1))))
  parse <- function(lines) as.matrix(utils::read.table(text = lines, comment.char = "#"))
  dat <- lapply(seq_along(runs), function(i) {
    k <- runs[i]
    get <- function(f) read_file(sprintf("R%d/%d.01/%s", k, k, f))
    starter <- get("starter.ss")
    files <- sprintf("%s.%d.01.ss", c("data","control"), k)
    stopifnot(all(startsWith(starter[7:8], files)))
    ctl <- get(files[2])
    m <- parse(grep("^[^#].*#_mgp[FM]_gp1_M *$", ctl, value = TRUE))
    adj <- parse(grep("^5 [1-5] .*#_vadj_af_mn_", ctl, value = TRUE))
    stopifnot(nrow(m) == 2L, all(m[, 3] == M[i]), all(m[, 7] < 0),
      sum(grepl("^1 #_f_method ", ctl)) == 1L, # Pope
      nrow(adj) == 5L, all(adj[, 2] == 1:5), all(adj[2:5, 3] == .25))
    list(lines = get(files[1]), weight = adj[1, 3])
  })
  x <- dat[[3]]$lines
  stopifnot(all(vapply(dat, function(z) identical(z$lines, x), logical(1))),
    grepl("3.30.16.00", x[5], fixed = TRUE), length(x) == 393L,
    identical(sub(" .*", "", x[12:13]), c("1935","2021")),
    all(parse(x[14:17]) == c(1,12,2,1)),
    all(as.numeric(parse(x[32:36])[, 2]) == c(-1,1,1,1,1)),
    all(parse(x[255]) == 1:60), all(parse(x[153:157])[, 3] == 0))
  catch <- parse(x[57:143])
  ind <- parse(x[160:218])
  aa <- parse(x[288:340])
  means <- parse(x[260])
  sds <- parse(x[261])
  stopifnot(all(catch[, 1] == 1935:2021), all(catch[, 2:3] == 1),
    all(catch[, 5] == .01), all(ind[, 2] == 6), all(ind[, 4:5] > 0),
    ncol(aa) == 129L, all(aa[, 2] == 6), all(aa[, 4] == 3), all(aa[, 5] == 0),
    all(aa[, 6] == 2), all(aa[, 7:8] == -1), all(aa[, 9] > 0),
    all(aa[, -(1:9)] >= 0), max(abs(rowSums(aa[, -(1:9)]) - 1)) < 2e-8,
    all(means == (0:60 + .5)), ncol(sds) == 61L, all(sds > 0))
  labels <- c("Trawl+", "Queen Charlotte Sound synoptic trawl survey",
    "West Coast Vancouver Island synoptic trawl survey",
    "West Coast Haida Gwaii synoptic trawl survey",
    "Goose Island Gully historical trawl survey")
  ref <- function(lines) paste(url, "R75/75.01/data.75.01.ss", lines, "(identical data for all five Base runs)")
  # Corroborate native catches and index estimates with the independently
  # tabulated series. Keep published bootstrap CVs and CPUE SEs separate.
  i <- which(inputs$type == "catch" & inputs$measure == "total_biomass")
  j <- match(inputs$year[i], catch[, 1])
  stopifnot(length(i) == 87L, !anyNA(j), !anyDuplicated(j),
    max(abs(catch[j, 4] - inputs$value[i])) < .5, catch[87, 4] == catch[86, 4])
  inputs$value[i] <- catch[j, 4]
  inputs$source_type[i] <- "native_model"
  inputs$source_reference[i] <- ref("lines 57-143")
  inputs$transformation[i] <- ""
  inputs$notes[i] <- "Coastwide reconstructed catch including releases. The 2021 model input repeats 2020. Table A.4 rounds these values and gives a partial catch for 2021."
  catch_se <- inputs[i, ]
  catch_se$measure <- "catch_se"
  catch_se$basis <- "native_scale"
  catch_se$value <- catch[j, 5]
  catch_se$unit <- "SS3 catch_se"
  catch_se$notes <- "Supplied SE of log catch. The assessment treats catches as known."
  i <- which(inputs$measure %in% c("total_biomass","relative_abundance_index") & inputs$type == "index")
  fleet <- ifelse(inputs$measure[i] == "relative_abundance_index", 1L, match(inputs$survey[i], labels))
  j <- match(paste(fleet, inputs$year[i]), paste(ind[, 3], ind[, 1]))
  stopifnot(length(i) == 59L, !anyNA(j), !anyDuplicated(j),
    max(abs(inputs$value[i] - ind[j, 4])) < .00051)
  # SS_global.tpl get_data_timing() uses one-based real months for
  # surveys. Fleet 1 has timing -1 and Pope F_method 1, so the fishery
  # and its CPUE use the midseason branch in SS_expval.tpl.
  timing <- function(f, month) ifelse(f == 1L, .5, (month - 1) / 12)
  inputs$sampling_time[i] <- timing(fleet, ind[j, 2])
  surv <- i[fleet > 1]
  inputs$notes[surv] <- paste(inputs$notes[surv],
    "SS3 survey timing flag 1 and real month 6 give 5/12. Appendix E.2 describes midyear.")
  inputs$source_reference[surv] <- paste(inputs$source_reference[surv], ref("lines 32-36 and 185-218"))
  cp <- i[fleet == 1]
  inputs$value[cp] <- ind[j[fleet == 1], 4]
  inputs$source_type[cp] <- "native_model"
  inputs$source_reference[cp] <- ref("lines 160-184")
  inputs$notes[cp] <- paste(inputs$notes[cp], "SS3 uses the more precise index recorded here. The initial SE and the final SS3 observation error are separate records.")
  sd <- inputs[i, ]
  sd$measure <- "log_index_sd"
  sd$unit <- "log scale"
  sd$basis <- "log_scale"
  sd$source_type <- "native_model"
  sd$source_reference <- ref("lines 160-218")
  sd$value <- ind[j, 5]
  sd$notes <- "Observation error supplied in the SS3 SE column for a lognormal index (error type 0). CPUE includes process error. Table bootstrap uncertainty is reported separately."
  n <- rep(seq_len(nrow(aa)), each = 120L)
  fleet <- aa[n, 3]
  obs <- pacific_database_row("inputs", assessment_id = id,
    type = ifelse(fleet == 1, "catch", "index"), measure = "proportion_at_age",
    basis = "proportion_numbers", fleet = ifelse(fleet == 1, "Trawl+", ""),
    survey = ifelse(fleet == 1, "", labels[fleet]), sex = rep(c("female","male"), each = 60L),
    region = ifelse(fleet == 1, "PMFC 3CD+5ABCDE", "BC coast"),
    year = aa[n, 1], year_basis = "calendar_year", age = 1:60,
    unit = "proportion", value = as.vector(t(aa[, -(1:9)])), sampling_time = timing(fleet, aa[n, 2]),
    source_type = "native_model", source_reference = ref("lines 288-340"),
    observation_id = paste(labels[fleet], aa[n, 1]), sample_size = aa[n, 9],
    age_error = aa[n, 6], partition = aa[n, 5],
    notes = paste("Joint female and male observed proportions by number, age 60+.",
      "Original Nsamp before fleet and run-specific adjustments. Source zeros retained.",
      ifelse(fleet == 1, "Flag -1 and Pope use midyear for the fishery.",
        "Survey flag 1 with month 6 gives 5/12. Appendix E.2 describes midyear.")))
  key <- function(z) paste(z$observation_id, z$sex, z$age)
  m <- match(key(bars), key(obs))
  stopifnot(nrow(bars) == 2867L, !anyNA(m), !anyDuplicated(m), !anyDuplicated(key(obs)),
    setequal(obs$observation_id, bars$observation_id),
    all(obs$value[m] > 0), max(abs(obs$value[m] - bars$value)) < .023,
    all(vapply(split(seq_len(nrow(bars)), bars$observation_id),
      function(i) stats::cor(obs$value[m[i]], bars$value[i]) > .95, logical(1))))
  age_error <- pacific_database_row("inputs", assessment_id = id, type = "biology",
    measure = rep(c("age_error_mean_age", "ageing_error_sd"), each = 61),
    basis = rep(c("native_scale", "age_error_sd"), each = 61), age_error = 2L,
    age = 0:60, value = c(means, sds), unit = "years", region = "BC coast",
    source_type = "native_model", source_reference = ref("lines 260-261"),
    notes = "Ageing error definition 2 for all 53 samples. Age is the true model age. No sample uses definition 1.")
  weights <- pacific_database_row("assumptions", assessment_id = id, component = "age_composition",
    setting = paste0("Trawl_Nsamp_multiplier_R", runs), region = "BC coast", fleet = "Trawl+",
    value = as.character(vapply(dat, function(z) z$weight, numeric(1))),
    source_reference = paste(url, sprintf("R%d/%d.01/control.%d.01.ss", runs, runs, runs), "vadj_af_mn_fishery"),
    notes = "Apply only to the named fixed-M run. Survey multipliers are 0.25 for all five components.")
  ii <- which(assumptions$setting %in% c("abundance_index_timing", "age_composition_timing"))
  stopifnot(length(ii) == 2L, all(as.numeric(assumptions$value[ii]) == .5))
  assumptions$value[ii] <- "Trawl+ 0.5 and surveys 5/12"
  assumptions$notes[ii] <- paste("Appendix E.2 describes midyear for all observations.",
    "SS3 uses month 6 for surveys (flag 1), and the midpoint for Trawl+ (flag -1, Pope).")
  assumptions$source_reference[ii] <- paste(assumptions$source_reference[ii], ref("lines 14-17, 32-36, 160-218 and 288-340"))
  assessments$repository_url <- url
  assessments$notes <- paste("Coastwide annual two-sex SS3 assessment with five fixed-M Base runs.",
    "Shared native inputs verified across the five archived components. File headers say 3.30.16.00 and the report says 3.30.17.01.",
    "Composite posterior trajectories remain partial. No annual N or instantaneous F at age.")
  list(inputs = rbind(inputs, obs, age_error, catch_se, sd),
       assumptions = rbind(assumptions, weights), assessments = assessments)
}

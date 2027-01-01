# Supplemental observations and states for the 2026 ICES assessments.
# Supply the five canonical tables or slices for the six assessment IDs.
# The returned data frames can be checked before updating working tables.
eu_2026_ids <- c(
  plaice = "ices_plaice_english_channel_7d_2026",
  turbot = "ices_turbot_north_sea_2026_summary",
  witch = "ices_wit_27_3a47d_2026",
  whiting = "ices_whg_27_7b_ce_k_2026",
  ling = "ices_ling_faroe_5b_2026",
  sole = "ices_sole_20_24_2026_summary"
)

eu_2026_sha <- function(file) {
  digest::digest(readBin(file, "raw", n = file.size(file)), algo = "sha256", serialize = FALSE)
}

eu_2026_sources <- function(root) {
  src <- read.csv(file.path(root, "data-raw/provenance/ices_europe_2026/sources.csv"),
                  stringsAsFactors = FALSE)
  src$path <- file.path(root, "source_cache", src$file)
  stopifnot(!anyDuplicated(src$file), all(file.exists(src$path)),
            all(file.size(src$path) == src$bytes),
            all(vapply(src$path, eu_2026_sha, character(1)) == src$sha256))
  src
}

# Read the published tables from the two individual WGNSSK chapters.
wg_2026_table <- function(pdf, number, width) {
  start <- grep(paste0("Table ", number, "."), pdf, fixed = TRUE)
  if (length(start) != 1L) stop("Table heading: ", number, " (", length(start), ")")
  z <- pdf[seq.int(start, length(pdf))]
  next_head <- grep("^Table [12][02][.]", z)[2L]
  if (is.finite(next_head)) z <- head(z, next_head - 1L)
  rows <- grep("^(19|20)[0-9]{2} +[0-9N.-]", z, value = TRUE)
  fields <- strsplit(rows, "[[:space:]]+")
  fields <- fields[lengths(fields) == width + 1L]
  m <- do.call(rbind, fields)
  stopifnot(nrow(m) > 0L, !anyDuplicated(m[, 1L]))
  m[m == "NA"] <- NA_character_
  index <- m[, 1L]
  x <- m[, -1L, drop = FALSE]
  storage.mode(x) <- "numeric"
  rownames(x) <- index
  x
}

eu_2026_recovery <- function(db, root = ".") {
  ids <- eu_2026_ids
  src <- eu_2026_sources(root)
  pdf <- function(name) {
    p <- src$path[basename(src$path) == name]
    stopifnot(length(p) == 1L)
    trimws(unlist(strsplit(pdftools::pdf_text(p), "\n", fixed = TRUE)))
  }
  nw <- pdf("69947223.pdf")
  ns <- pdf("69947253.pdf")
  A <- db$assessments[match(ids, db$assessments$assessment_id), ]
  stopifnot(identical(as.character(A$assessment_id), unname(ids)))
  I <- db$inputs[db$inputs$assessment_id %in% ids, ]
  O <- db$outputs[db$outputs$assessment_id %in% ids, ]
  H <- db$assumptions[db$assumptions$assessment_id %in% ids, ]
  # Only these input and setting rows receive changes to existing metadata.
  upd <- rep(FALSE, nrow(I))
  changed <- rep(FALSE, nrow(H))
  errors <- rep(FALSE, nrow(O))
  set <- function(setting, value, ref, notes) {
    k <- which(H$assessment_id == id & H$setting == setting)
    stopifnot(length(k) == 1L)
    H$value[k] <<- value
    H$source_reference[k] <<- ref
    H$notes[k] <<- notes
    changed[k] <<- TRUE
  }
  settings <- function(component, setting, value, ref, notes) {
    data.frame(assessment_id = id, component, fleet = NA_character_, survey = NA_character_,
      sex = NA_character_, region = NA_character_, season = NA_character_,
      setting, value, source_reference = ref, notes)
  }
  as_grid <- function(m) {
    if (is.null(dim(m))) m <- matrix(m, nrow = 1L)
    z <- expand.grid(age = seq_len(ncol(m)), year = if (is.null(rownames(m))) NA_integer_
                     else as.integer(rownames(m)))
    z$value <- as.vector(t(m))
    z[!is.na(z$value), ]
  }
  inp <- function(z, type, measure, basis, unit, ref, notes, survey = NA_character_,
                  fleet = NA_character_, sampling_time = NA_real_, source = "official_table",
                  transformation = NA_character_, region = NA_character_) {
    data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex = NA_character_,
      region, season = NA_character_, year = z$year,
      year_basis = ifelse(is.na(z$year), NA_character_, "calendar_year"), age = z$age,
      value = z$value, unit, sampling_time, source_type = source, source_reference = ref,
      transformation, notes, observation_id = NA_character_, length_bin = NA_real_,
      length_bin_lower = NA_real_, length_bin_upper = NA_real_, sample_size = NA_real_,
      age_error = NA_character_, partition = NA_character_, weight_bin = NA_real_)
  }
  out <- function(m, type, measure, unit, ref, notes, survey = NA_character_) {
    z <- as_grid(m)
    data.frame(assessment_id = id, type, measure, fleet = NA_character_, survey,
      sex = NA_character_, region = NA_character_, season = NA_character_,
      year = z$year, age = z$age, age_group = NA_character_, value = z$value,
      se = NA_real_, lwr = NA_real_, upr = NA_real_, unit, source_type = "official_table",
      source_reference = ref, notes, scenario = NA_character_)
  }
  publication <- "ICES WGNSSK 2026, doi:10.17895/ices.pub.32676345.v2, Table "
  annual <- function(measure, years) {
    v <- O[O$assessment_id == id & O$measure == measure, ]
    v$value[match(years, v$year)]
  }
  id <- ids[["plaice"]]
  pn <- wg_2026_table(nw, "12.3.1.2", 7)
  pf <- wg_2026_table(nw, "12.3.1.1", 7)
  stopifnot(identical(as.integer(rownames(pn)), 1980:2025),
            identical(rownames(pn), rownames(pf)))
  agree <- function(x, y, tol) {
    if (length(x) != length(y) || anyNA(x) || anyNA(y) || max(abs(x-y)) > tol)
      stop("Series check: ", id, " ", deparse(substitute(x)), " ", length(y),
           " pairs, maximum discrepancy ", max(abs(x-y), na.rm = TRUE))
  }
  agree(pn[, 1], annual("recruitment", 1980:2025), 0.501)
  agree(rowMeans(pf[, 3:6]), annual("Fbar", 1980:2025), 0.000501)
  P <- rbind(
    out(pn, "population", "numbers_at_age", "thousand fish", paste0(publication, "12.3.1.2"),
        "SAM estimated stock numbers. Age 7 is 7+. Rounded to thousands."),
    out(pf, "mortality", "fishing_mortality_at_age", "per year", paste0(publication, "12.3.1.1"),
        "SAM estimates. Age 7 is 7+. The arithmetic mean over ages 3-6 reproduces ICES Fbar."))
  A$notes[1] <- paste("The WGNSSK 2026 assessment reports N and F by age for 1980-2025.",
    "Fbar ages 3-6 agrees with SAG 22484. The archive specifies 3-7.",
    "The 2026 recruitment and SSB are forecasts. No local fit states were substituted.")

  id <- ids[["turbot"]]
  ref <- function(k) paste0(publication, "20.", k)
  ttab <- function(k, width = 8L) wg_2026_table(ns, paste0("20.", k), width)
  tn <- ttab(16)
  tf <- ttab(15)
  tsb <- ttab(13, 6)
  stopifnot(identical(as.integer(rownames(tn)), 1981:2025),
            identical(rownames(tf), rownames(tn)), identical(rownames(tsb), rownames(tn)))
  agree(tn[, 1], annual("recruitment", 1981:2025), 0.501)
  agree(rowMeans(tf[, 2:6]), annual("Fbar", 1981:2025), 0.000501)
  agree(tsb[, 5], annual("SSB", 1981:2025), 0.501)
  total <- out(tsb[, 2, drop = FALSE], "biomass", "total_biomass", "tonnes", ref(13),
               "TSB and printed Low and High. Interval level unspecified in this table.")
  total$age <- NA_integer_
  total$lwr <- tsb[, 1]
  total$upr <- tsb[, 3]
  u <- "native survey index (unit unresolved)"
  est <- "Internal SAM weight estimate. Age 8 is 8+."
  T_out <- rbind(
    total, out(tn, "population", "numbers_at_age", "thousand fish", ref(16),
      "Stock numbers. Age 8 is 8+. Rounded to thousands."),
    out(tf, "mortality", "fishing_mortality_at_age", "per year", ref(15),
        "Ages 7 and 8+ share an F state. Fbar covers ages 2-6."),
    out(ttab(6), "biology", "catch_weight_at_age", "kg per fish", ref(6), est),
    out(ttab(7), "biology", "weight_at_age", "kg per fish", ref(7), est),
    out(ttab(17), "catch", "predicted_catch", "thousand fish", ref(17),
        "Predicted landed numbers. Age 8 is 8+. Discards excluded."),
    out(ttab(19, 7), "index", "predicted_index", u, ref(19),
        "Fitted survey index. Age 7 is 7+.", "BTS+COAST"),
    out(ttab(21), "index", "predicted_index", u, ref(21),
        "Fitted survey index. Age 8 is 8+.", "BSAS"))
  vec <- function(pattern) {
    line <- grep(pattern, ns, value = TRUE)
    stopifnot(length(line) == 1L)
    a <- as.numeric(tail(strsplit(line, "[[:space:]]+")[[1]], 8))
    stopifnot(all(is.finite(a)))
    as_grid(a)
  }
  tw <- function(m, type, measure, k, notes)
    inp(as_grid(m), type, measure, "kg_per_fish", "kg per fish", ref(k), notes)
  tland <- ttab(3)
  stopifnot(identical(as.integer(rownames(tland)), c(1981:1990, 1998L, 2003:2025)))
  T_in <- rbind(
    inp(as_grid(tland), "catch", "numbers_at_age", "numbers", "thousand fish", ref(3),
        "SOP-corrected landings, age 8+. Printed zeros retained. No values for 1991-97 or 1999-2002.",
        fleet = "Landings"),
    tw(ttab(4), "catch_weight", "catch_weight_at_age", 4,
       "Raw landed weights. Printed zeros retained. SAM estimates catch weights internally."),
    tw(ttab(5), "weight", "weight_at_age", 5,
       "Raw Q2 landings weights used to estimate stock weights. Age 8 is 8+."),
    inp(as_grid(ttab(10, 7)), "index", "numbers_at_age", "index_scale", u, ref(10),
        "Combined abundance index. Age 7 is 7+. Missing entries omitted.", survey = "BTS+COAST"),
    inp(as_grid(ttab(11)), "index", "numbers_at_age", "index_scale", u, ref(11),
        "BSAS abundance index. Age 8 is 8+.", survey = "BSAS"),
    inp(vec("^natural mortality +0[.]61"), "M", "natural_mortality_at_age", "per_year",
        "per year", ref(8), "Fixed age-specific M. Age 8 is 8+."),
    inp(vec("^maturity +0 +0[.]01"), "maturity", "maturity_at_age", "proportion",
        "proportion", ref(8), "Fixed maturity. Age 8 is 8+."),
    inp(vec("^Harvest +0 +0"), "biology", "fraction_F_before_spawning", "proportion",
        "proportion", ref(9), "No fishing mortality before spawning."),
    inp(vec("^Natural mortality +0 +0"), "biology", "fraction_M_before_spawning", "proportion",
        "proportion", ref(9), "No natural mortality before spawning."))
  T_in$measure[which(T_in$survey == "BTS+COAST" & T_in$age == 7)] <- "index_by_age_group"
  T_set <- settings(c("catch", "biology", "fishing_mortality", "index"),
    c("landings_observations", "weight_model", "age_range", "tuning_series"),
    c("SOP-corrected landings, ages 1-8+. Discards excluded.",
      "Catch and stock weights estimated in SAM with Gaussian Markov random fields.",
      "Shared F at ages 7 and 8+. Fbar ages 2-6.", "BTS+COAST ages 1-7+ and BSAS ages 1-8+."),
    "ICES WGNSSK 2026, sections 20.2-20.3, Tables 20.3-20.16",
    "2026 assessment. Historical years 1981-2025.")
  A$model_family[2] <- "SAM"
  A$framework_year[2] <- 2025
  A$notes[2] <- paste("The 2026 WGNSSK assessment supplies historical inputs and estimates through 2025.",
    "SAG 22472 also includes 2026 forecasts of SSB and recruitment.",
    "This update retains the summary ID and is separate from the 2025 M9 benchmark.")

  # The printed landings in years without age data are especially useful.
  # Supply one continuous aggregate series, marking overlap with landed numbers.
  p <- grep("^Table 20[.]1[.]", ns)
  r <- grep("^Table 20[.]2[.]", ns)
  raw <- grep("^(19|20)[0-9]{2} +[0-9]", ns[p:r], value = TRUE)
  z <- do.call(rbind, lapply(strsplit(raw, "[[:space:]]+"), function(t) as.numeric(t[1:2])))
  stopifnot(identical(as.integer(z[, 1]), 1981:2025))
  T_in <- rbind(T_in, inp(data.frame(year = z[, 1], age = NA_integer_, value = z[, 2]),
    "catch", "landings_biomass", "biomass", "tonnes", ref(1),
    "SOP-corrected landings. Overlaps observed landings at age where reported.",
    fleet = "Landings"))

  # No code from the downloaded model files is evaluated. The two data lists
  # must agree on every observation, timing fraction and observation weight.
  sam <- function(name, tolF) {
    file <- src$file[endsWith(src$file, paste0(name, "/run/model.RData"))]
    stopifnot(length(file) == 1L)
    env <- new.env(parent = emptyenv())
    base <- file.path(root, "source_cache", dirname(file))
    load(file.path(base, "data.RData"), envir = env)
    load(file.path(base, "model.RData"), envir = env)
    m <- unclass(env$fit)
    d <- env$dat
    for (key in c("years", "aux", "logobs", "weight", "sampleTimes")) {
      stopifnot(identical(d[[key]], m$data[[key]]))
    }
    # Independent report cells establish identity even where the file name
    # alone could denote a provisional run.
    for (kind in c("numbers_at_age", "fishing_mortality_at_age")) {
      w <- O[O$assessment_id == id & O$measure == kind, ]
      y <- match(w$year, d$years)
      i <- w$age - m$conf$minAge + 1L
      stopifnot(nrow(w) > 100L, !anyNA(y), all(i > 0))
      pos <- which(O$assessment_id == id & O$measure == kind)
      if (kind == "numbers_at_age") {
        sd <- m$plsd$logN[cbind(i, y)]
        agree(exp(m$pl$logN[cbind(i,y)]), w$value, 0.50001)
      } else {
        key <- m$conf$keyLogFsta[1, i] + 1L
        F <- numeric(length(i))
        has <- key > 0
        F[has] <- exp(m$pl$logF[cbind(key[has], y[has])])
        agree(F, w$value, tolF)
        sd <- rep(NA_real_, length(i))
        sd[has] <- m$plsd$logF[cbind(key[has], y[has])]
      }
      use <- is.finite(sd)
      stopifnot(all(sd[use] > 0), sum(!use) == if (id == ids[["sole"]] &&
        kind == "fishing_mortality_at_age") 42L else 0L)
      at_row <- pos[use]
      where <- paste0("https://stockassessment.org/datadisk/stockassessment/userdirs/user3/",
                      name, "/run/model.RData")
      O$se[at_row] <<- sd[use]
      O$source_reference[at_row] <<- paste0(sub(" \\+ SE: .*", "", O$source_reference[at_row]),
                                              " + SE: ", where)
      O$notes[at_row] <<- paste0(sub(" Conditional SAM.*", "", O$notes[at_row]),
        " Conditional SAM SE is on the log scale (fit$plsd$", if (kind == "numbers_at_age")
          "logN" else "logF", "). Published point estimate retained.")
      errors[at_row] <<- TRUE
    }
    obs <- as.data.frame(d$aux)
    obs$value <- exp(d$logobs)
    obs$precision <- d$weight
    obs$time <- d$sampleTimes[obs$fleet]
    obs <- obs[is.finite(obs$value), ]
    list(d = d, m = m, x = obs, ref = paste0(
      "https://stockassessment.org/datadisk/stockassessment/userdirs/user3/", name, "/run/data.RData"))
  }
  ix <- function(rows) which(I$assessment_id == id & rows)
  timed <- function(rows, times, reference) {
    stopifnot(length(rows) == length(times), !anyNA(times))
    I$sampling_time[rows] <<- times
    I$source_reference[rows] <<- paste0(sub(" \\+ SAM timing: .*", "", I$source_reference[rows]),
                                      " + SAM timing: ", reference)
    upd[rows] <<- TRUE
  }
  at <- function(idx, v) {
    k <- match(paste(I$year[idx], I$age[idx]), paste(v$year, v$age))
    stopifnot(!anyNA(k))
    v[k, ]
  }
  native <- function(x, survey, unit, ref, note, region = NA_character_)
    inp(x, "index", "numbers_at_age", "index_scale", unit, ref, note,
        survey = survey, sampling_time = x$time, source = "native_model",
        transformation = "Exponentiated finite SAM log observations.", region = region)
  weight <- function(x, survey, ref, note, region = NA_character_) {
    x$value <- x$precision
    stopifnot(all(is.finite(x$value) & x$value > 0))
    inp(x, "index", "relative_precision_weight", "relative_precision",
        "relative precision", ref, note, survey = survey, sampling_time = x$time,
        source = "native_model", region = region)
  }
  fractions <- function(obj, years, fleet, region) {
    z <- obj$d$landFrac
    dim(z) <- dim(z)[1:2]
    rownames(z) <- obj$d$years
    grid <- as_grid(z[as.character(years), , drop = FALSE])
    grid$age <- grid$age + obj$m$conf$minAge - 1L
    stopifnot(all(grid$value >= 0 & grid$value <= 1))
    inp(grid, "catch", "landings_fraction_at_age", "proportion", "proportion",
        obj$ref, "SAM landFrac as supplied for the residual catch.",
        fleet = fleet, region = region, source = "native_model")
  }

  id <- ids[["witch"]]
  w <- sam("wit.27.3a47d_2026", 0.005001)
  stopifnot(all(attr(w$d, "fleetNames")[2:3] == c("IBTS-Q1", "IBTS+BTSQ3")))
  x <- subset(w$x, fleet %in% 2:3)
  stopifnot(nrow(x) == 185L, all(x$year %in% 2009:2025))
  label <- ifelse(x$fleet == 2, "IBTS Q1", "Combined IBTS-BTS Q3")
  region <- "Subarea 4 and divisions 3.a and 7.d"
  W_in <- rbind(native(x, label, u, w$ref,
    "Q1 ages 2-7+ and Q3 ages 2-6+. The age indices replace the earlier biomass indices from 2009.",
    region), fractions(w, 2009:2025, "Total catch", region))
  grouped <- which((W_in$survey == "IBTS Q1" & W_in$age == 7) |
                     (W_in$survey == "Combined IBTS-BTS Q3" & W_in$age == 6))
  W_in$measure[grouped] <- "index_by_age_group"
  W_in$notes[grouped] <- paste0("Native survey plus group ", W_in$age[grouped],
                                "+. Population ages extend to 10+.")
  stopifnot(length(grouped) == 34L)
  k <- ix(I$type == "catch" & I$measure == "numbers_at_age")
  catch <- at(k, subset(w$x, fleet == 1 & year >= 2009))
  agree(I$value[k], catch$value * 1000, 1.00001)
  I$unit[k] <- "fish"
  I$notes[k] <- paste("Table 23.4 reports individual fish. The native SAM values in thousands",
                       "agree after accounting for rounding. Age 10 is 10+.")
  I$source_reference[k] <- paste0("WGNSSK 2026 Table 23.4 and ", w$ref)
  upd[k] <- TRUE
  k <- ix(I$measure == "relative_biomass_index")
  h <- ifelse(I$survey[k] == "IBTS Q1", 5L, 6L)
  a <- w$x[match(paste(I$year[k], h), paste(w$x$year, w$x$fleet)), ]
  agree(I$value[k], a$value / 1e6, 0.00501)
  timed(k, a$time, w$ref)
  set("survey age data", "Q1 ages 2-7+ and Q3 ages 2-6+ in 2009-2025", w$ref,
      "Native timing 0.09221455 and 0.62754290. Two missing Q1 cells omitted.")
  set("catch-at-age multiplier", "1 fish in Table 23.4", w$ref,
      "All 170 table entries agree with native thousands multiplied by 1000 within one fish.")
  A$notes[3] <- paste("WGNSSK 2026 N and F by age match the native SAM run for all 1950-2025 cells.",
    "The 2009-2025 surveys, timing and landings fractions are native. Catch numbers are in fish.",
    "Pre-1950 initialization years are excluded.")
  A$model_url[3] <- sub("data.RData$", "model.RData", w$ref)

  id <- ids[["whiting"]]
  g <- sam("whg.7b-ce-k_WGCSE_2026_advice_final", 0.000501)
  k <- ix(I$type == "catch" & I$measure == "numbers_at_age")
  agree(I$value[k], at(k, subset(g$x, fleet == 1))$value, 1e-7)
  G_in <- fractions(g, 1999:2025, unique(I$fleet[k]), unique(I$region[k]))
  k <- ix(I$type == "index" & I$measure == "numbers_at_age")
  a <- at(k, subset(g$x, fleet == 2))
  agree(I$value[k], a$value, 0.611)
  timed(k, a$time, g$ref)
  k <- ix(I$measure == "relative_biomass_index")
  z <- subset(g$x, fleet == 3)
  agree(I$value[k], z$value[match(I$year[k], z$year)], 0.00031)
  timed(k, rep(g$d$sampleTimes[3], length(k)), g$ref)
  set("landings_fraction_at_age", "Native annual landFrac at ages 0-7+", g$ref,
      "For the single residual catch fleet, 1999-2025.")
  set("survey_index", "VAST density ages 0-2 and French commercial LPUE", g$ref,
      "SAM sampleTimes are 0.835 and 0.5 respectively. Published index precision is retained.")
  A$notes[4] <- paste("The final WGCSE SAM object agrees with all 216 catch cells and all published N and F cells.",
    "The native file supplies landings fractions and exact VAST and commercial index times.",
    "Published estimates retain report precision.")
  A$model_url[4] <- sub("data.RData$", "model.RData", g$ref)

  id <- ids[["ling"]]
  l <- sam("lin.27.5b_wgdeep2026_final", 0.000501)
  k <- ix(I$type == "index" & I$measure == "relative_abundance_index")
  h <- ifelse(grepl("summer", I$survey[k]), 2L, 3L)
  a <- l$x[match(paste(I$year[k], I$age[k], h), paste(l$x$year, l$x$age, l$x$fleet)), ]
  e <- ix(I$measure == "effort")
  effort <- I$value[e][match(paste(I$year[k], I$survey[k]), paste(I$year[e], I$survey[e]))]
  agree(I$value[k], a$value * effort, 0.00001)
  stopifnot(nrow(a) == 494L, sum(a$precision == 0.1) == 51L, l$m$conf$fixVarToWeight == 0)
  timed(k, a$time, l$ref)
  I$notes[k] <- paste("Published numbers are retained. SAM divides by the matching annual survey effort.",
                       "Use the corresponding relative precision weight for the fitted index.")
  L_in <- weight(a, I$survey[k], l$ref, "Direct SAM weight for the matching survey, age and year.", "Faroes")
  set("sampling_time_fraction_year", "Spring 0.25 and summer 0.75", l$ref,
      "Native SAM sampleTimes. No calendar approximations.")
  set("gear_change_downweighting", "Relative precision 0.1 for 51 cells, 1 otherwise", l$ref,
      "Summer 2021-2023 and spring 2022-2024. Native fixVarToWeight is zero.")
  A$notes[5] <- paste("WGDEEP native N and F match all published cells.",
    "The model divides each survey value by the corresponding effort.",
    "The native file supplies survey timing and observation weights. Physical effort units remain unresolved.")

  id <- ids[["sole"]]
  s <- sam("sole20_24_2026_new", 0.000501)
  k <- ix(I$type == "catch" & I$measure == "numbers_at_age")
  agree(I$value[k], at(k, subset(s$x, fleet == 1))$value, 1e-7)
  sw <- s$d$stockMeanWeight
  k <- ix(I$type == "weight" & I$age >= 2)
  agree(I$value[k], sw[cbind(match(I$year[k], s$d$years), I$age[k])], 1e-9)
  stopifnot(all(sw == s$d$catchMeanWeight[, , 1]), all(s$d$natMor == 0.1),
            all(s$d$propF == 0), all(s$d$propM == 0),
            all(s$d$propMat[, 1:2] == 0), all(s$d$propMat[, 3:9] == 1),
            identical(as.integer(rownames(sw)), 1984:2025))
  k <- ix(I$type == "index" & I$source_type == "official_table")
  stopifnot(length(k) == 393L)
  I$notes[k] <- paste("WGBFAS Table 6.5, retained for comparison only. The applied SAM tuning",
    "series have distinct labels. Do not use the printed table as additional observations.")
  upd[k] <- TRUE
  z <- subset(s$x, fleet > 1)
  stopifnot(all(table(z$fleet) == c(180, 98, 110)), max(z$age[z$fleet == 3]) == 8,
            sum(z$year == 2025 & z$fleet == 2) == 9L, s$m$conf$fixVarToWeight == 0)
  lab <- c("SAM Q4Solesurvey", "SAM Gillnetters", "SAM Trawlers")
  q4 <- subset(z, fleet == 2)
  S_in <- rbind(
    native(z, lab[z$fleet - 1L], "native survey-index units", s$ref,
           "Applied tuning series. Keep separate from the descriptive report table."),
    weight(q4, lab[1], s$ref, "SAM relative precision, matched to the applied Q4 series."),
    inp(as_grid(sw[, 1, drop = FALSE]), "weight", "weight_at_age", "kg_per_fish",
        "kg per fish", s$ref, "Age 1. The annual stock and catch weight observations coincide.",
        source = "native_model"),
    inp(as_grid(s$d$natMor[1, ]), "M", "natural_mortality_at_age", "per_year",
        "per year", s$ref, "Fixed across all years.", source = "native_model"),
    inp(as_grid(s$d$propMat[1, ]), "maturity", "maturity_at_age", "proportion",
        "proportion", s$ref, "Fixed across all years.", source = "native_model"),
    inp(as_grid(s$d$propF[1, , 1]), "biology", "fraction_F_before_spawning", "proportion",
        "proportion", s$ref, "Fixed across all years.", source = "native_model"),
    inp(as_grid(s$d$propM[1, ]), "biology", "fraction_M_before_spawning", "proportion",
        "proportion", s$ref, "Fixed across all years.", source = "native_model"))
  set("tuning_series", "SAM Q4Solesurvey ages 1-9, Gillnetters 2-8 and Trawlers 2-6", s$ref,
      "Timing 0.9, 0.56 and 0.875 respectively. Table 6.5 is contextual only.")
  set("native_model_files", "sole20_24_2026_new", s$ref,
      "The native catch and weight matrices and fitted age states match WGBFAS at report precision.")
  A$notes[6] <- paste("Retain the summary ID for the 2026 SAM assessment.",
    "The applied indices, timings and Q4 precision weights are from sole20_24_2026_new.",
    "The separate Table 6.5 indices differ and are retained only as context.")
  list(inputs = rbind(T_in, W_in, G_in, L_in, S_in), outputs = rbind(P, T_out),
       assumptions = T_set, revised = list(assessments = A, inputs = I[upd, ],
         assumptions = H[changed, ], outputs = O[errors, ]))
}

# Compare working records to cached SAM fits and reports, without running an
# importer or fitting a model. Keys and dimensions always come from the source.
sam_source_ids <- c(
  blue = "ices_bluewhiting_northeast_atlantic_2026",
  cod = "ices_cod_northeast_arctic_2026",
  haddock = "ices_haddock_north_sea_2026",
  western = "ices_herring_western_baltic_2026",
  whiting = "ices_whiting_north_sea_2026",
  pout = "ices_norway_pout_north_sea_2026_benchmark",
  iceland = "ices_haddock_iceland_2025",
  herring = "ices_herring_north_sea_2026",
  spring = "ices_herring_norwegian_spring_2025",
  plaice = "ices_plaice_north_sea_2026",
  saithe = "ices_saithe_north_sea_2026",
  sprat = "ices_sprat_baltic_2026"
)

# One pass per table, even when checking several stocks.
read_sam_sources <- function(ids = sam_source_ids) {
  source("R/stream_tables.R", local = TRUE)
  source("R/read_database.R", local = TRUE)
  tables <- c("assessments", "assumptions", "inputs", "outputs")
  local <- .saio_local_tables("database")
  setNames(lapply(tables, function(tab) local$read(tab, ids, "assessment_id")), tables)
}

sam_surface <- function(years, ages, x, ...) {
  stopifnot(length(x) == length(years) * length(ages))
  data.frame(expand.grid(year = years, age = ages), value = as.numeric(x), ...)
}

# Locate by caption, retain explicit years, and reject truncated or duplicate
# rows. Some reports use spaces between thousands and wider gaps between ages.
sam_report <- function(text, caption, years, width, grouped = FALSE) {
  start <- which(startsWith(text, paste("Table", caption)))
  if (length(start) != 1L) stop("Ambiguous caption for ", caption)
  end <- which(seq_along(text) > start & grepl("^Table [0-9]", text))
  body <- text[start:(if (length(end)) end[1] - 1L else length(text))]
  body <- sub("^([0-9]{4})[*]+ ", "\\1 ", body)
  rows <- grep("^(19|20)[0-9]{2} +", body, value = TRUE)
  rows <- rows[as.integer(substr(rows, 1, 4)) %in% years]
  fields <- strsplit(rows, if (grouped) " {2,}" else " +")
  if (!identical(as.integer(substr(rows, 1, 4)), as.integer(years)) ||
      any(lengths(fields) != width + 1L)) stop("Unexpected rows or columns in ", caption)
  cells <- gsub(" ", "", unlist(fields))
  cells[cells %in% c(".", "NA")] <- NA_character_
  values <- as.numeric(cells)
  if (any(is.na(values) & !is.na(cells))) stop("Invalid number in ", caption)
  matrix(values, nrow = length(rows), byrow = TRUE)[, -1, drop = FALSE]
}

audit_sam_sources <- function(db, ids = sam_source_ids) {
  stopifnot(length(ids) > 0, !anyDuplicated(ids), all(ids %in% sam_source_ids))
  do.call(rbind, lapply(unname(ids), function(id) {
    stock <- names(sam_source_ids)[match(id, sam_source_ids)]
    rows <- lapply(db[c("assessments", "inputs", "assumptions", "outputs")],
      function(z) as.data.frame(z)[z$assessment_id %in% id, , drop = FALSE])
    counts <- c(inputs = 0L, assumptions = 0L, outputs = 0L)
    errors <- character()
    fail <- function(...) errors <<- c(errors, paste0(...))
    normalize <- function(x) chartr("\u2013", "-", as.character(x))

    check <- function(table, type, measure, expected, unit = NULL) {
      z <- rows[[table]]
      z <- z[z$type == type & z$measure == measure, , drop = FALSE]
      label <- paste(table, type, measure)
      keys <- setdiff(names(expected), c("value", "sampling_time", "se", "lwr", "upr"))
      key <- function(x) do.call(paste, c(lapply(x[keys], normalize), sep = "|"))
      want <- key(expected)
      have <- key(z)
      m <- match(want, have)
      if (!length(want) || anyDuplicated(want) || anyDuplicated(have) ||
          length(have) != length(want) || anyNA(m)) {
        return(fail(label, " keys: ", length(have), " records vs ", length(want),
          " source, first difference ", c(setdiff(want, have), setdiff(have, want))[1]))
      }
      if (!is.null(unit) && !all(z$unit %in% unit)) return(fail(label, " unit"))
      if (table == "inputs" && identical(unit, "g per fish") &&
          !all(z$basis %in% "g_per_fish")) return(fail(label, " basis must be g_per_fish"))
      for (field in setdiff(names(expected), keys)) {
        x <- z[[field]][m]
        y <- expected[[field]]
        # E.g. plaice 2026 recruitment has a point estimate but no limits.
        missing <- field %in% c("lwr", "upr") & is.na(x) & is.na(y)
        bad <- which(!missing & (!is.finite(x) | !is.finite(y) |
          abs(x - y) > 1e-10 * pmax(1, abs(y))))
        if (length(bad)) {
          j <- bad[1]
          return(fail(label, " ", field, " ", want[j], ": ", x[j], " vs ", y[j],
            " (", length(bad), " different)"))
        }
      }
      counts[[table]] <<- counts[[table]] + length(want)
    }
    input <- function(...) check("inputs", ...)
    output <- function(...) check("outputs", ...)
    assumption <- function(setting, pattern, survey = NULL, component = NULL) {
      a <- rows$assumptions
      keep <- a$setting %in% setting
      if (!is.null(survey)) keep <- keep & a$survey %in% survey
      if (!is.null(component)) keep <- keep & a$component %in% component
      if (sum(keep) != 1L || !grepl(pattern, normalize(a$value[keep]))) {
        return(fail("assumptions ", paste(setting, collapse = "/"), " ", survey,
          " expected ", pattern))
      }
      counts[["assumptions"]] <<- counts[["assumptions"]] + 1L
    }
    run <- rows$assessments
    tryCatch({
      stopifnot(nrow(run) == 1L, run$model_family == if (stock == "pout") "SESAM" else "SAM")
      cache_id <- if (stock == "spring") "ices_herring_norwegian_spring_2026" else id
      cache <- file.path("source_cache", run$stock_id, cache_id)
      files <- c(blue = "model.RData", cod = "baserun_model.RData",
        haddock = "run__model.RData", western = "model.RData",
        whiting = "NSwhiting_2026n_model.RData", pout = "native/sum.RData")
      if (stock %in% names(files)) {
        e <- new.env(parent = baseenv())
        load(file.path(cache, files[[stock]]), envir = e)
        if (stock == "pout") {
          sam_pout(e$sesamsum, input, output, assumption)
        } else {
          sam_native(stock, e$fit, cache, input, output, assumption)
        }
      } else {
        sam_published(stock, cache, input, output, assumption)
      }
      if (counts[["inputs"]] != nrow(rows$inputs)) fail("input coverage incomplete")
      if (counts[["outputs"]] != nrow(rows$outputs)) fail("output coverage incomplete")
    }, error = function(e) fail(conditionMessage(e)))
    data.frame(assessment_id = id, inputs = counts[[1]], assumptions = counts[[2]],
      outputs = counts[[3]], errors = paste(errors, collapse = "; "))
  }))
}

sam_native <- function(stock, fit, cache, input, output, assumption) {
  d <- fit$data
  cfg <- fit$conf
  years <- d$years
  ages <- cfg$minAge:cfg$maxAge
  fyears <- if (stock %in% c("cod", "haddock")) head(years, -1) else years
  fleets <- attr(d, "fleetNames")
  fleet <- d$aux[, "fleet"]
  stopifnot(cfg$maxAgePlusGroup[1] == 1, d$fleetTypes[1] == 0,
    all(d$fleetTypes[-1] == 2), ncol(fit$pl$logN) == length(years))
  assumption(c("Fbar_age_range", "Fbar_ages"), paste0("^", paste(cfg$fbarRange, collapse = "-"), "$"))
  if (stock %in% c("western", "whiting")) {
    assumption("model_age_range", paste0("^ages ", min(ages), "-", max(ages),
      "[+], recruitment at age ", min(ages), "$"))
  } else {
    assumption("recruitment_age", paste0("^", min(ages), "$"))
    assumption(c("modeled_years", "model_years"), paste0("^", paste(range(years), collapse = "-"), "$"))
    assumption(c("modeled_ages", "model_ages"), paste0("^", paste(range(ages), collapse = "-"), "(;|$)"))
  }
  if (stock == "western") {
    stopifnot(cfg$stockRecruitmentModelCode == 61, cfg$corFlag == 2,
      all(cfg$keyLogFsta[1, ] == c(0:7, 7)), all(d$propF == 0.168), all(d$propM == 0.25))
    assumption("stock_recruitment", "hockey-stick")
    assumption("age_process_correlation", "^AR[(]1[)] across ages$")
    assumption("age_state_sharing", "ages 7 and 8 share one F state")
    assumption("spawning_fractions", "^propF=0[.]168; propM=0[.]25$")
  } else {
    stopifnot(cfg$corFlag %in% c(0, 2))
    assumption("process", if (cfg$corFlag == 0) "Independent" else "[Aa]ge-correlated|AR[(]1[)]",
      component = "F")
  }
  for (j in seq_along(fleets)[-1]) {
    if (stock != "western") assumption("sampling_time", paste0("^", d$sampleTimes[j], "$"), fleets[j])
  }
  catch <- data.frame(year = d$aux[, "year"], age = d$aux[, "age"],
    value = exp(d$logobs), fleet = switch(stock, blue = "Commercial catch",
      western = , whiting = "Total catch", "Residual catch"))
  index <- data.frame(catch[c("year", "age", "value")], survey = fleets[fleet],
    sampling_time = d$sampleTimes[fleet])
  observed <- is.finite(d$logobs)
  input("catch", "numbers_at_age", catch[observed & fleet == 1, ], "thousand fish")
  input("index", "numbers_at_age", index[observed & fleet != 1, ])
  if (any(is.finite(d$weight))) {
    w <- which(is.finite(d$weight))
    input("index", "relative_precision_weight", transform(index[w, ], value = d$weight[w]))
    input("index", "log_index_sd", transform(index[w, ], value = 1 / sqrt(d$weight[w])))
    if (stock == "whiting") {
      # The published CVs skip the leading marker. Fitted weights include it.
      cv <- function(file, survey, years, ages) {
        raw <- read.table(file.path(cache, "NSwhiting_2026n/data", file), skip = 5)
        stopifnot(all(raw[[1]] == 1))
        sam_surface(years, ages, as.matrix(raw[-1]), survey = survey)
      }
      input("index", "relative_standard_error", rbind(
        cv("Q1_Mod10_CV.dat", "IBTS-Q1", 1983:2026, 1:6),
        cv("Q3_Mod9_CV.dat", "IBTS-Q3", 1991:2025, 0:6)))
    }
  }

  surface <- function(x, constant = FALSE) {
    stopifnot(dim(x)[2] == length(ages))
    z <- sam_surface(head(years, dim(x)[1]), ages, x)
    if (constant) z <- unique(transform(z, year = NA_integer_))
    z[is.finite(z$value), ]
  }
  kg <- c("kg", "kg per fish")
  input("weight", "weight_at_age", surface(d$stockMeanWeight), kg)
  input("catch_weight", "weight_at_age", surface(d$catchMeanWeight), kg)
  input("M", "natural_mortality_at_age", surface(d$natMor, stock == "western"), "per year")
  input("maturity", "maturity_at_age", surface(d$propMat, stock == "western"), "proportion")
  if (stock != "blue") {
    input("biology", "fraction_F_before_spawning", surface(d$propF, stock == "western"))
    input("biology", "fraction_M_before_spawning", surface(d$propM, stock == "western"))
  }
  if (stock %in% c("haddock", "whiting")) {
    input("catch", "landings_fraction_at_age", surface(d$landFrac))
    input("catch_weight", "landings_weight_at_age", surface(d$landMeanWeight), kg)
    input("catch_weight", "discard_weight_at_age", surface(d$disMeanWeight), kg)
  }

  # A catch age can share an F state with another age. Native state keys start at zero.
  f <- fit$pl$logF[cfg$keyLogFsta[1, ] + 1L, seq_along(fyears)]
  n <- exp(fit$pl$logN)
  output("population", "numbers_at_age", surface(t(n)), "thousand fish")
  output("mortality", "fishing_mortality_at_age", surface(t(exp(f))), "per year")
  output("population", "total_numbers", data.frame(year = years, value = colSums(n)))
  if (stock %in% c("western", "blue", "whiting")) {
    m <- if (stock == "whiting") exp(fit$pl$logNM[seq_along(years), ]) else d$natMor
    output("mortality", "natural_mortality_at_age", surface(m), "per year")
  }
  summary <- function(key, yrs = years) {
    x <- fit$sdrep$value
    v <- exp(x[names(x) == key])[seq_along(yrs)]
    # Printed summaries are rounded. Whiting has native intermediate-year additions.
    printed <- stock == "western" | (stock == "whiting" & (yrs < 2026 | key == "logssb"))
    v[printed] <- round(v[printed], if (key == "logfbar") 3 else 0)
    data.frame(year = yrs, value = v)
  }
  output("biomass", "SSB", summary("logssb"), c("t", "tonnes"))
  output("biomass", "total_biomass", summary("logtsb"), c("t", "tonnes"))
  output("recruitment", "recruitment", summary("logR"), "thousand fish")
  output("mortality", "Fbar", summary("logfbar", fyears), "per year")
  if (stock == "blue") {
    sd_groups <- function(keys, estimates) {
      k <- sort(unique(keys[keys >= 0]))
      group <- vapply(k, function(i) paste(unique(range(ages[keys == i])), collapse = "-"), "")
      data.frame(age_group = group, value = exp(estimates[k + 1L]))
    }
    output("population", "process_sd", sd_groups(cfg$keyVarLogN, fit$pl$logSdLogN))
    output("mortality", "process_sd", sd_groups(cfg$keyVarF[1, ], fit$pl$logSdLogFsta))
    output("catch", "observation_sd", sd_groups(cfg$keyVarObs[1, ], fit$pl$logSdLogObs))
    output("index", "observation_sd", transform(
      sd_groups(cfg$keyVarObs[2, ], fit$pl$logSdLogObs), survey = fleets[2]))
  }
  if (stock != "western") {
    catch$value <- index$value <- exp(fit$rep$predObs)
    keep <- if (stock == "blue") rep(TRUE, length(observed)) else observed
    for (pred in if (stock == "haddock") c(FALSE, TRUE) else stock != "cod") {
      output("catch", if (pred) "predicted_catch" else "numbers_at_age",
        catch[keep & fleet == 1, c("year", "age", "value")])
      output("index", if (pred) "predicted_index" else "numbers_at_age",
        index[keep & fleet != 1, c("year", "age", "survey", "value")])
    }
    for (parameter in if (stock == "haddock") c("q", "q_power") else "q") {
      k <- if (parameter == "q") cfg$keyLogFpar else cfg$keyQpow
      p <- if (parameter == "q") fit$pl$logFpar else fit$pl$logQpow
      pos <- which(k >= 0, arr.ind = TRUE)
      output("catchability", parameter, data.frame(age = ages[pos[, 2]],
        survey = fleets[pos[, 1]], value = exp(p[k[pos] + 1L])))
    }
  }
}

sam_pout <- function(fit, input, output, assumption) {
  d <- fit$data
  season <- function(t) paste0("Q", 1 + (t %% 1) * 4)
  surveys <- c(NA, "IBTS Q1 (north of 57N)", "EGFS Q3",
    "SGFS Q3 (age-0 through 2012; ages 1-3+ thereafter)",
    "IBTS other countries Q3", "SGFS Q3 age 0 (2013 onward)")
  stopifnot(all(d$ages == 0:3), all(d$times[d$recruitTimes == 1] %% 1 == 0.5),
    all(diff(d$times) == 0.25))
  assumption("model_age_range", "^ages 0-3[+], recruitment at age 0$")
  assumption("Fbar_ages", paste0("^", paste(d$fbarrange, collapse = "-"), "$"))
  assumption("recruitment_timing", "^Q3$")
  assumption("quarter_length", "^0[.]25 year$")
  obs <- data.frame(year = floor(d$t1), season = season(d$t1),
    age = d$ageFrom, value = d$obs)
  catch <- d$fleet == 1
  group <- d$ageTo != d$ageFrom
  stopifnot(all(d$ageFrom[group] == 2 & d$ageTo[group] == 3 & d$fleet[group] == 5))
  input("catch", "numbers_at_age", transform(obs[catch, ], fleet = "Total catch"), "million fish")
  obs$survey <- surveys[d$fleet]
  index <- transform(obs, sampling_time = d$t1 %% 1 + 0.125)
  for (s in surveys[-1]) {
    tm <- unique(index$sampling_time[which(index$survey == s)])
    assumption("sampling_time", paste0("^", tm, "$"), s)
  }
  input("index", "numbers_at_age", index[!catch & !group, ])
  input("index", "index_by_age_group", index[group, ])
  q <- lapply(seq_along(fit$pl$logQ), function(i) {
    cells <- which(d$keyLogQ == i - 1L, arr.ind = TRUE)
    ages <- d$ages[cells[, 2]]
    data.frame(survey = surveys[cells[1, 1]], age = if (length(ages) == 1) ages else NA,
      age_group = if (length(ages) > 1) paste(range(ages), collapse = "-") else
        if (ages == 3) "3+" else NA_character_, value = exp(fit$pl$logQ[i]))
  })
  output("catchability", "q", do.call(rbind, q))
  obs$value <- exp(fit$rep$predObs)
  output("catch", "predicted_catch", obs[catch, c("year", "season", "age", "value")])
  output("index", "predicted_index", obs[!catch, ])

  aux <- function(value) data.frame(year = floor(d$auxt1),
    season = season(d$auxt1), age = d$auxage, value = value)
  input("M", "natural_mortality_at_age", aux(d$auxM), "per year")
  input("weight", "weight_at_age", unique(transform(aux(d$auxSW / 1000), year = NA_integer_)), "kg per fish")
  input("catch_weight", "weight_at_age", aux(d$auxCW / 1000), "kg per fish")
  input("catch_weight", "discard_weight_at_age", aux(d$auxDW / 1000), "kg per fish")
  input("maturity", "maturity_at_age", unique(data.frame(year = NA, age = d$auxage, value = d$auxPM)))
  time <- data.frame(year = floor(d$times), season = season(d$times))
  state <- function(slot) {
    data.frame(time[rep(seq_len(nrow(time)), each = length(d$ages)), ],
      age = d$ages, value = as.numeric(exp(fit$pl[[slot]])), se = as.numeric(fit$plsd[[slot]]))
  }
  # Age 0 in Q3 is the reported recruitment state. Its native limits
  # independently check both the log scale and the order of the quarters.
  q3 <- d$recruitTimes == 1
  r <- fit$pl$logN[1, q3]
  s <- fit$plsd$logN[1, q3]
  stopifnot(max(abs(r - fit$logrecr)) < 1e-10,
    max(abs(r - 2 * s - fit$logrecr.lo), abs(r + 2 * s - fit$logrecr.hi)) < 1e-10)
  f <- exp(fit$pl$logF[2:3, ])
  w <- sweep(f, 2, colSums(f), "/") * fit$plsd$logF[2:3, ]
  # The SE of log mean F must be compatible with the two marginal SEs
  # for a correlation in [-1, 1]. The joint covariance is unavailable.
  fbar_se <- log(fit$FBAR.hi / fit$FBAR.lo) / 4
  stopifnot(max(abs(colMeans(f) - fit$FBAR)) < 1e-10,
    all(fbar_se >= abs(w[1, ] - w[2, ])), all(fbar_se <= colSums(w)))
  output("population", "numbers_at_age", state("logN"), "million fish")
  output("mortality", "fishing_mortality_at_age", state("logF"), "per year")
  output("population", "total_numbers", data.frame(time, value = colSums(exp(fit$pl$logN))))
  output("biomass", "SSB", data.frame(time, value = fit$SSB, lwr = fit$SSB.lo, upr = fit$SSB.hi))
  output("mortality", "Fbar", data.frame(time, value = fit$FBAR, lwr = fit$FBAR.lo, upr = fit$FBAR.hi))
  output("recruitment", "recruitment", data.frame(year = unique(time$year), value = exp(fit$logrecr),
    lwr = exp(fit$logrecr.lo), upr = exp(fit$logrecr.hi)), "million fish")
}

sam_published <- function(stock, cache, input, output, assumption) {
  finite <- function(x) x[is.finite(x$value), , drop = FALSE]
  age <- function(age, value) data.frame(year = NA, age = age, value = value)
  series <- function(year, value) data.frame(year = year, value = value)
  catch <- function(x) input("catch", "numbers_at_age", x, "thousand fish")
  index <- function(x) input("index", "numbers_at_age", finite(x))
  weight <- function(x, unit = c("kg", "kg per fish")) input("weight", "weight_at_age", x, unit)
  catch_weight <- function(x, unit = c("kg", "kg per fish")) input("catch_weight", "weight_at_age", x, unit)
  maturity <- function(x) input("maturity", "maturity_at_age", x)
  mortality <- function(x) input("M", "natural_mortality_at_age", x, "per year")
  numbers <- if (stock %in% c("spring", "sprat")) "million fish" else "thousand fish"
  n <- function(x) {
    output("population", "numbers_at_age", x, numbers)
    output("population", "total_numbers", aggregate(value ~ year, x, sum), numbers)
  }
  f <- function(x) output("mortality", "fishing_mortality_at_age", x, "per year")
  summaries <- function(rec, ssb, fbar = NULL) {
    output("recruitment", "recruitment", rec, numbers)
    output("biomass", "SSB", ssb, if (stock == "spring") "thousand tonnes" else c("t", "tonnes"))
    if (!is.null(fbar)) output("mortality", "Fbar", fbar, "per year")
  }
  if (stock == "iceland") {
    read_had <- function(name) read.csv(file.path(cache, paste0("HAD_", name, ".csv")),
      na.strings = c("", "NA"), check.names = FALSE)
    table <- function(name, ...) {
      x <- read_had(name)
      if (name != "numbers_at_age") x <- x[x$Year <= 2024, ]
      ages <- as.integer(names(x)[-(1:3)])
      stopifnot(identical(ages, 1:12))
      sam_surface(x$Year, ages, as.matrix(x[as.character(ages)]), ...)
    }
    assumption("age_structure", "^Ages 1-12[+].*1979$")
    assumption("recruitment_age", "^Recruitment at age 1$")
    assumption("natural_mortality", "^Fixed M=0[.]2 per year for all ages$")
    assumption("pre_spawn_mortality", "^F fraction before spawning 0[.]4; M fraction before spawning 0[.]3$")
    catch(table("catch_at_age"))
    weight(table("stock_weights"), "g per fish")
    catch_weight(table("catch_weights"), "g per fish")
    mortality(age(1:12, 0.2))
    maturity(table("stock_maturity"))
    index(rbind(table("smb", survey = "IS-SMB"), table("smh", survey = "IS-SMH")))
    n(table("numbers_at_age"))
    f(table("f"))
    x <- read_had("assessment")
    summary <- function(var) data.frame(year = x$year, value = x[[var]],
      lwr = x[[paste0("low_", var)]], upr = x[[paste0("high_", var)]])
    summaries(summary("recruitment"), summary("ssb"))
    output("biomass", "reference_biomass", summary("refbio"))
    return(invisible(NULL))
  }

  if (stock == "saithe") {
    # The 2026 assessment has separate intermediate-year assumptions on p.564.
    pages <- pdftools::pdf_text(file.path(cache, "WGNSSK_2026.pdf"))
    text <- trimws(unlist(strsplit(pages[513:564], "\n", fixed = TRUE)))
  } else {
    file <- switch(stock, herring = "North_Sea_herring_chapter.txt",
      spring = "wgwide_2025_extracted_text.txt", plaice = "wgnssk_2026_plaice_chapter.txt",
      sprat = "wgbfas_2026_report.txt")
    text <- trimws(readLines(file.path(cache, file), warn = FALSE, encoding = "UTF-8"))
  }
  table <- function(caption, ...) sam_report(text, caption, ...)
  surface <- function(caption, years, ages, ...) {
    sam_surface(years, ages, table(caption, years, length(ages)), ...)
  }
  vector <- function(label, ages) {
    line <- grep(paste0("^", label, " *[0-9]"), text, value = TRUE)
    stopifnot(length(line) == 1L)
    x <- scan(text = substring(line, nchar(label) + 1L), quiet = TRUE)
    stopifnot(length(x) == length(ages))
    age(ages, x)
  }

  if (stock == "herring") {
    # HAWG 2.6.2.7, FLSAM control range.
    stopifnot(any(grepl("^0 +8 +8 +1947 +2026 +2 +6$", text)))
    assumption("modeled_years", "^1947-2026$")
    assumption("ages", "^0-8 winter rings; plus group 8[+]$")
    assumption("recruitment_age", "^0 winter rings$")
    assumption("excluded_years", "^1978-1979$")
    obs <- function(no, yr = 1947:2025, ages = 0:8, ...) {
      z <- surface(paste0("2.6.1.", no, " North Sea"), yr, ages, ...)
      z[is.finite(z$value) & z$value >= 0, ]
    }
    maturity(obs(2))
    mortality(obs(3))
    weight(obs(4))
    catch_weight(obs(5))
    catch(obs(6))
    index(rbind(obs(7, 1989:2025, 1:8, survey = "HERAS"),
      obs(8, 1992:2026, 0, survey = "IBTS0"),
      obs(9, 1984:2026, 1, survey = "IBTS-Q1"),
      obs(10, 1998:2025, 0:5, survey = "IBTS-Q3")))
    # The report shows 1972. The represented larval series begins in 1973.
    dates <- c("01-15 Sep", "16-30 Sep", "01-15 Oct", "16-31 Oct")
    lai <- function(no, label, windows) {
      z <- obs(no, 1972:2025, seq_along(windows), survey = label)
      z$season <- windows[z$age]
      z[z$year >= 1973, c("year", "survey", "season", "value")]
    }
    input("index", "larval_abundance_index", rbind(
      lai(11, "LAI-SNS", c("16-31 Dec", "01-15 Jan", "16-31 Jan")),
      lai(12, "LAI-CNS", dates), lai(13, "LAI-BUN", dates[1:2]),
      lai(14, "LAI-ORSH", dates[1:2])))
    start <- which(startsWith(text, "Table 2.6.2.2 "))
    end <- which(startsWith(text, "Table 2.6.2.3 "))
    rows <- grep("^(HERAS|IBTS|LAI-)", text[start:end], value = TRUE)
    q <- read.table(text = rows, col.names = c("survey", "age", "value", "cv", "lwr", "upr"))
    output("catchability", "q", q[names(q) != "cv"])
    yr <- 1947:2026
    n(surface("2.6.2.3 ", yr, 0:8))
    f(surface("2.6.2.4 ", yr, 0:8))
    # The first physical line of each row holds all point estimates.
    start <- which(startsWith(text, "Table 2.6.2.6 "))
    end <- which(startsWith(text, "Table 2.6.2.7 "))
    x <- grep("^(19|20)[0-9]{2} ", text[start:end], value = TRUE)
    value <- function(col) series(yr, vapply(strsplit(x, " +"),
      function(v) as.numeric(v[col]), numeric(1)))
    stopifnot(all(value(1)$value == yr))
    summaries(value(2), value(8), value(14))
    output("biomass", "total_biomass", value(5))
    output("catch", "total_biomass", value(11))
  }

  if (stock == "spring") {
    yr <- 1988:2024
    stopifnot(any(grepl("M=0.15 was used for ages 3 and older and M=0.9", text, fixed = TRUE)))
    assumption("model_years", "^1988-2024$")
    assumption("model_ages", "^2-12[+]$")
    assumption("recruitment_age", "^2$")
    assumption("Fbar_ages", "^5-12[+]$")
    assumption("natural_mortality", "^0[.]9 at age 2; 0[.]15 at ages 3[+]$")
    mortality(age(2:15, c(0.9, rep(0.15, 13))))
    older <- function(caption, years = yr, ...) {
      x <- surface(caption, years, 0:15, ...)
      x[x$age >= 2, ]
    }
    catch(older("4.4.3.1."))
    weight(older("4.4.4.2."))
    maturity(older("4.4.5.1.", 1950:2025, year_basis = "birth_cohort"))
    # The aligned extraction retains blank age cells that text splitting loses.
    raw <- read.csv(file.path(cache, "wgwide_2025_age_tables.csv"))
    aligned <- function(code, ages, survey = NULL) {
      x <- finite(raw[raw$table_id == code & raw$year %in% yr & raw$age %in% ages,
        c("year", "age", "value")])
      if (!is.null(survey)) x$survey <- if (survey == "NASF") {
        ifelse(x$year <= 2008, "NASF_1988_2008", "NASF_2015_onward")
      } else survey
      x
    }
    catch_weight(aligned("4.4.4.1", 2:15))
    index(rbind(aligned("4.4.7.1", 3:12, "NASF"), aligned("4.4.7.2", 2, "IESNS_Barents"),
      aligned("4.4.7.3", 3:12, "IESNS_Norwegian_Sea"), aligned("4.4.7.4", 2:3, "BESS")))
    input("catch", "relative_standard_error", aligned("4.4.8.1", 2:12))
    input("index", "relative_standard_error", rbind(aligned("4.4.8.2", 3:12, "NASF"),
      aligned("4.4.8.3", 2, "IESNS_Barents"), aligned("4.4.8.4", 3:12, "IESNS_Norwegian_Sea"),
      aligned("4.4.8.5", 3:12, "RFID")))
    n(surface("4.5.1.2 ", 1988:2025, 2:12))
    f(surface("4.5.1.3 ", 1988:2025, 2:12))
    x <- table("4.5.1.4 ", yr, 10)
    z <- table("4.5.1.4 ", 2025, 6)
    summary <- function(col) series(1988:2025, c(x[, col], z[, col]))
    summaries(summary(1), summary(4), series(yr, x[, 8]))
    output("catch", "total_biomass", series(yr, x[, 7]))
  }

  if (stock == "plaice") {
    yr <- 1957:2025
    assumption("model_years", "^1957-2025$")
    assumption("model_ages", "^1-10; age 10 is the plus group$")
    assumption("recruitment_age", "^1$")
    assumption("Fbar_ages", "^2-6$")
    catch(surface("11.2.4. Plaice", yr, 1:10))
    weight(surface("11.2.6. Plaice", yr, 1:10))
    mortality(vector("Natural mortality ", 1:10))
    maturity(vector("Maturity ", 1:10))
    # Table 11.2.11 puts SNS1 and SNS2 on the same physical lines.
    block <- text[which(startsWith(text, "Table 11.2.11. Plaice")):
      which(startsWith(text, "Table 11.3.1. Plaice"))]
    block <- grep("^(19|20)[0-9]{2} ", block, value = TRUE)
    section <- function(i, years, ages, label, timing, offset = 0L) {
      fields <- strsplit(block[i + seq_along(years)], " +")
      z <- do.call(rbind, lapply(fields, function(v) {
        v[v == "NA"] <- NA_character_
        as.numeric(v[offset + seq_len(length(ages) + 1L)])
      }))
      stopifnot(all(z[, 1] == years))
      sam_surface(years, ages, z[, -1], survey = label, sampling_time = timing)
    }
    index(rbind(section(0, 1985:1995, 1:8, "BTS-Isis", 0.75),
      section(11, 1996:2025, 1:10, "BTS-IBTS Q3", 0.75),
      section(41, 1970:1999, 1:6, "SNS1", 0.75),
      section(41, 2000:2025, 1:6, "SNS2", 0.75, 7),
      section(71, 2007:2025, 1:8, "IBTS Q1", 0.125)))
    n(surface("11.3.4. Plaice", yr, 1:10))
    f(surface("11.3.3. Plaice", yr, 1:10))
    xml <- xml2::read_xml(file.path(cache, "ices_sag_2026_key_22489.xml"))
    fish <- xml2::xml_find_all(xml, ".//Fish_Data")
    field <- function(tag) as.numeric(xml2::xml_text(xml2::xml_find_first(fish, tag)))
    summary <- function(tag) finite(data.frame(year = field("Year"), value = field(tag),
      lwr = field(paste0("Low_", tag)), upr = field(paste0("High_", tag))))
    summaries(summary("Recruitment"), summary("StockSize"), summary("FishingPressure"))
  }

  if (stock == "saithe") {
    yr <- 1967:2025
    assumption("model_years", "^1967-2025$")
    assumption("model_ages", "^3-10; age 10 is the plus group$")
    assumption("recruitment_age", "^3$")
    assumption("Fbar_ages", "^4-7$")
    catch(surface("14.3.5. Saithe", yr, 3:10))
    catch_weight(surface("14.3.8. Saithe", yr, 3:10))
    weight(surface("14.3.11. Saithe", yr, 3:10))
    maturity(surface("14.3.12. Saithe", yr, 3:10))
    mortality(vector("Natural mortality ", 3:10))
    early <- table("14.3.13. Saithe", 1992:1999, 6)
    late <- table("14.3.13. Saithe", 2000:2025, 7)
    index(sam_surface(1992:2025, 3:8, rbind(early, late[, 1:6]), survey = "NS-IBTS Q3-Q4"))
    input("index", "relative_biomass_index", data.frame(year = 2000:2025, value = late[, 7],
      survey = "Combined commercial trawl CPUE"))
    n(surface("14.4.3. Saithe", yr, 3:10))
    f(surface("14.4.2. Saithe", yr, 3:9))
    x <- table("14.6.1. Saithe", yr, 12)
    # Last row has a different layout. Match the separate forecast fields on
    # the original pages before combining them with historical estimates.
    stopifnot(grepl("2026 +96955[*] +102288[*][*] +115676[*][*] +199092[*][*]", pages[563]),
      grepl("2026 +94 008 +96 955", pages[564]), grepl("0[.]321 [(]TAC constraint[)]", pages[564]))
    summary <- function(col, last) series(1967:2026, c(x[, col], last))
    summaries(summary(2, 96955), summary(5, 115676), summary(8, 0.321))
    output("biomass", "total_biomass", summary(11, 199092))
  }

  if (stock == "sprat") {
    yr <- 1974:2025
    assumption("fitted_years", "^1974-2025$")
    assumption("model_ages", "^1-8; age 8 is a plus group$")
    assumption("recruitment_age", "^1$")
    assumption("Fbar_ages", "^3-5$")
    catch(surface("7.6. Sprat", yr, 1:8))
    x <- surface("7.7. Sprat", yr, 1:8)
    weight(x, "g per fish")
    catch_weight(x, "g per fish")
    m <- surface("7.8. Sprat", yr, 1:8)
    mortality(m)
    output("mortality", "natural_mortality_at_age", m)
    constant <- function(no) {
      pos <- which(startsWith(text, paste0("Table 7.", no, ". Sprat")))
      line <- grep("^1974-2025 ", text[pos + 1:7], value = TRUE)
      stopifnot(length(line) == 1)
      age(1:8, scan(text = substring(line, 10), quiet = TRUE))
    }
    maturity(constant(9))
    input("biology", "fraction_M_before_spawning", constant(10))
    input("biology", "fraction_F_before_spawning", constant(11))
    survey <- function(no, years, ages, label, time) {
      z <- table(paste0("7.", no, if (no == 15) " SPRAT" else ". Sprat"),
        years, length(ages) + 1L, grouped = TRUE)
      sam_surface(years, ages, z[, -1], survey = label,
        fleet = paste("Fleet", no - 11), sampling_time = time)
    }
    index(rbind(survey(12, 2000:2025, 1:8, "BIAS_October_SD22_29_32_recent", 0.8),
      survey(13, 1991:2008, 1:8, "BIAS_October_SD22_29_early", 0.8),
      survey(14, 2001:2025, 1:8, "BASS_May_SD24_26_28", 0.375),
      survey(15, 2010:2026, 1, "BIAS_October_age0_shifted_to_age1", 0.8)))
    n(surface("7.18. Sprat", 1974:2026, 1:8))
    f(surface("7.19. Sprat", yr, 1:8))
    x <- table("7.17. Sprat", yr, 9)
    z <- table("7.17. Sprat", 2026, 6)
    interval <- function(col) {
      block <- if (col == 7) x else rbind(x[, 1:6], z)
      data.frame(year = 1973 + seq_len(nrow(block)), value = block[, col],
        lwr = block[, col + 1L], upr = block[, col + 2L])
    }
    summaries(interval(1), interval(4), interval(7))
  }
}

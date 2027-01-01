# After the seven stock imports, run this script from the SAIO root with
# --write. Without the flag it checks the native files and previews counts.
source("data-raw/scripts/shared/us_source_checks.R", local = TRUE)

us_bam_compositions <- function(mode = "preview") {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  manifest <- utils::read.csv("data-raw/provenance/shared/us_bam_extras_c3e8050/sources.csv",
    stringsAsFactors = FALSE)
  rev <- "c3e80505343e8f8bc1881d23afb68db54aed362c"
  marker <- paste0("https://github.com/nikolaifish/bamExtras/blob/", rev, "/data/")
  ids <- unique(manifest$assessment_id)
  stopifnot(length(ids) == 7L, nrow(manifest) == 14L, all(manifest$revision == rev),
    !anyDuplicated(manifest$file))
  tables <- us_read_tables(ids)
  folder <- "source_cache/shared/us_bam_extras_c3e8050"
  load_artifact <- function(id, file) {
    row <- manifest[manifest$assessment_id == id & manifest$file == file, ]
    path <- file.path(folder, file)
    stopifnot(nrow(row) == 1L, file.size(path) == row$bytes)
    us_verify_file(path, row$sha256)
    env <- new.env(parent = emptyenv())
    object <- load(path, envir = env)
    stopifnot(length(object) == 1L, paste0(object, ".RData") == file)
    env[[object]]
  }
  verify_results <- function(id, x, terminal) {
    # The printed N tables use thousands of fish, and F is annual. Compare
    # every available source-table cell, including any recorded extra year.
    base <- tables$outputs[tables$outputs$assessment_id == id, ]
    stopifnot(x$parms$endyr == terminal, min(x$t.series$year) == x$parms$styr)
    for (measure in c("numbers_at_age","fishing_mortality_at_age","SSB")) {
      y <- base[base$measure == measure, ]
      if (measure == "SSB") {
        out <- x$t.series$SSB[match(y$year, x$t.series$year)]
        tolerance <- .50001
      } else {
        mat <- if (measure == "numbers_at_age") x$N.age / 1000 else x$F.age
        out <- mat[cbind(match(y$year, rownames(mat)), match(y$age, colnames(mat)))]
        tolerance <- if (measure == "numbers_at_age") .00501 else .000501
        stopifnot(!anyDuplicated(y[c("year","age")]), nrow(y) >= ncol(mat) * (terminal - x$parms$styr + 1))
      }
      stopifnot(all(x$parms$styr:terminal %in% y$year), all(is.finite(out)),
        max(abs(as.numeric(y$value) - out)) <= tolerance)
    }
  }

  series_name <- function(object, code) {
    if (object == "RedPorgy" && code == "rHB") return("Recreational headboat")
    if (object == "RedPorgy" && code == "sCT") return("SERFS chevron trap")
    if (object == "RedSnapper" && code == "sCT") return("SERFS chevron trap")
    if (object == "RedSnapper" && code == "rHB") return("Headboat")
    switch(code, cGN = "Commercial", cHL = "Commercial handline",
      cLL = "Commercial longline", cOT = "Commercial other", cTW = "Commercial trawl",
      rGN = "General recreational", rHB = "Headboat", rHB.D = "Headboat discards",
      cHL.D = "Commercial handline discards", rGN.D = "General recreational discards",
      sTV = "SERFS chevron trap/video", sCT = "MARMAP chevron trap",
      sVL = "MARMAP vertical longline", stop("Unmapped fleet: ", code))
  }
  # Some length matrices are pooled. The apparent single years in the rdat
  # are plotting labels. Their components are specified in the dat input.
  pools <- list("Cobia.lcomp.cGN.ob" = list("1999" = 1986:2017),
    "GreaterAmberjack.lcomp.rGN.D.ob" = list("2013" = 2013:2017),
    "RedPorgy.lcomp.cTW.ob" = list("1977" = c(1977,1979,1984,1986:1988)),
    "RedSnapper.lcomp.cHL.D.ob" = list("2008" = 2007:2009,
      "2015" = c(2010,2011,2014:2016,2018,2019)))
  inputs <- outputs <- list()
  for (id in ids) {
    info <- manifest[manifest$assessment_id == id, ][1, ]
    object <- info$object
    df <- paste0("dat_", object, ".RData")
    rf <- paste0("rdat_", object, ".RData")
    x <- load_artifact(id, rf)
    d <- load_artifact(id, df)
    end <- tables$assessments$terminal_year[tables$assessments$assessment_id == id]
    stopifnot(x$info$species == info$species,
      grepl(paste0("SEDAR: ",info$sedar), d[5], fixed = TRUE))
    verify_results(id, x, end)
    clean <- trimws(sub("#.*$", "", d))
    raw_rows <- which(nzchar(clean))
    data <- lapply(clean[raw_rows], function(z)
      suppressWarnings(as.numeric(strsplit(z, "[[:space:]]+")[[1]])))
    # Match each archived observation matrix to its independently stored
    # model input block. No prediction, residual or effective-N rows enter.
    locate <- function(m) {
      cols <- which(lengths(data) == ncol(m))
      candidates <- cols[vapply(cols, function(k)
        all(vapply(seq_len(nrow(m)), function(r) {
          j <- k+r-1L
          j <= length(data) && length(data[[j]]) == ncol(m) &&
            all(is.finite(data[[j]])) && max(abs(data[[j]] - m[r, ])) < 1e-6
        }, logical(1))), logical(1))]
      stopifnot(length(candidates) == 1L)
      candidates
    }
    add <- function(type, measure, value, basis, unit, reference, ...) {
      pacific_database_row("inputs", assessment_id = id, type = type,
        measure = measure, value = value, basis = basis, unit = unit,
        source_type = "native_model", source_reference = reference, ...)
    }
    err <- x$age.error$error.mat
    ages <- as.integer(colnames(err))
    stopifnot(is.matrix(err), all(err == diag(nrow(err))),
      identical(rownames(err), colnames(err)), all(diff(ages) == 1))
    pos <- locate(err)
    inputs[[length(inputs) + 1L]] <- add("biology","age_error_probability",
      as.vector(err), "proportion", "probability",
      paste0(marker, df, " line ", raw_rows[pos], ", ", rf, " age.error$error.mat"),
      age = rep(ages, each = nrow(err)), age_error = rep(ages, times = ncol(err)),
      notes = "Supplied identity matrix. Columns are true ages. age_error names the observed row age.")
    for (nm in grep("^[al]comp[.].+[.]ob$", names(x$comp.mats), value = TRUE)) {
      m <- x$comp.mats[[nm]]
      start <- locate(m)
      yrs <- as.integer(rownames(m))
      bins <- as.numeric(colnames(m))
      prefix <- sub("[.]ob$", "", nm)
      code <- sub("^[al]comp[.]", "", prefix)
      j <- match(yrs, x$t.series$year)
      n <- x$t.series[[paste0(prefix,".n")]][j]
      fish <- x$t.series[[paste0(prefix,".nfish")]][j]
      stopifnot(!anyNA(j), all(yrs <= end), all(yrs == data[[start-3L]]),
        length(n) == nrow(m), length(fish) == nrow(m),
        all(n == data[[start-2L]]), all(fish == data[[start-1L]]),
        all(n > 0), all(fish > 0), all(diff(bins) > 0),
        all(m >= 0 & m <= 1), all(abs(rowSums(m)-1) <= .02501))
      if (object == "SpanishMackerel") {
        # Two existing series are pooled over years. Their rdat row labels
        # are plotting years, never a reason to replace the missing years.
        label <- switch(code, cHL = "Commercial handline", cG = "Commercial gillnet",
          cPT = "Commercial pound net", cC = "Commercial cast net",
          rGN = "General recreational", stop("Unknown Spanish mackerel fleet."))
        x0 <- tables$inputs
        z <- x0[which(x0$assessment_id == id & x0$measure == "proportion_at_age" &
          x0$fleet == label), ]
        stopifnot(startsWith(nm, "acomp."), nrow(z) == length(m))
        if (code %in% c("cHL", "cC")) {
          stopifnot(nrow(m) == 1L, all(is.na(z$year) | z$year == ""),
            all(grepl("Pooled across all years", z$notes, fixed = TRUE)))
          row <- rep(1L, nrow(z))
        } else row <- match(z$year, yrs)
        cells <- cbind(row, match(z$age, bins))
        stopifnot(!anyNA(cells), !anyDuplicated(cells, MARGIN = 1L),
          all(as.numeric(z$value) == m[cells]))
        next
      }
      age <- startsWith(nm,"acomp.")
      survey <- startsWith(code,"s")
      label <- series_name(object, code)
      yr <- yrs
      tag <- as.character(yrs)
      extra <- rep("", nrow(m))
      pooled <- pools[[paste(object,nm,sep=".")]]
      if (!is.null(pooled)) {
        stopifnot(identical(names(pooled), as.character(yrs)))
        for (r in seq_len(nrow(m))) {
          periods <- pooled[[r]]
          stopifnot(any(vapply(data, function(z) identical(as.numeric(periods), z), logical(1))))
          tag[r] <- paste0("pool",r)
          extra[r] <- paste0(" Pooled years ", paste(periods, collapse=","), ".")
        }
        yr[] <- NA_integer_
      }
      if (object == "RedGrouper" && nm == "acomp.sTV.ob")
        extra <- paste0(extra, " Native proportions retained, including the row summing to 0.975.")
      if (object %in% c("GreaterAmberjack","RedGrouper") && nm == "acomp.cHL.ob")
        extra <- paste0(extra, " This fitted input differs from the WP05 series. Do not combine the two.")
      k <- rep(seq_len(nrow(m)), each = ncol(m))
      reference <- paste0(marker, df, " lines ", raw_rows[start], "-", raw_rows[start+nrow(m)-1L],
        ", ", rf, " comp.mats$", nm)
      notes <- paste0("Observed BAM ", if (age) paste0("age proportions through ", max(bins), "+")
        else "length proportions with original millimetre bin labels",
        ". sample_size is the supplied .n before weighting. Source fish count ",fish,".",extra)
      inputs[[length(inputs)+1L]] <- add(if (survey) "index" else "catch",
        if (age) "proportion_at_age" else "proportion_at_length",
        as.vector(t(m)), "proportion_numbers", "proportion", reference,
        fleet = if (survey) "" else label, survey = if (survey) label else "",
        year = yr[k], year_basis = ifelse(is.na(yr[k]), "", "calendar_year"),
        age = if (age) rep(bins,nrow(m)) else NA_integer_,
        length_bin = if (age) NA_real_ else rep(bins,nrow(m)), sample_size = n[k],
        observation_id = paste("BAM", nm, tag[k], sep = "_"), notes = notes[k])
    }
    if (object %in% c("RedPorgy","RedGrouper","SpanishMackerel")) {
      j <- which(x$t.series$year <= end)
      yrs <- x$t.series$year[j]
      vals <- x$t.series$recruits[j]
      stopifnot(all(vals == x$N.age[match(yrs,rownames(x$N.age)),1]),
        length(yrs) == end - x$parms$styr + 1L)
      outputs[[length(outputs)+1L]] <- pacific_database_row("outputs",
        assessment_id = id, type = "recruitment", measure = "recruitment",
        age = min(ages), year = yrs, value = vals, unit = "fish",
        source_type = "native_model", source_reference = paste0(marker,rf," t.series$recruits"),
        notes = paste0("Fitted age-",min(ages)," recruitment in calendar year, consistent with the first N.age column. No forecast year or inferred uncertainty."))
    }
  }
  recovery <- list(inputs = do.call(rbind, inputs), outputs = do.call(rbind, outputs))
  us_check_or_add(recovery, tables, marker, mode)
}

if (sys.nframe() == 0L) us_bam_compositions(
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) "write" else "preview")

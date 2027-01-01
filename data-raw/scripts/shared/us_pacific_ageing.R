# Run from the SAIO root after the stock-specific PFMC imports.
source("data-raw/scripts/shared/us_source_checks.R", local = TRUE)

us_pacific_ageing <- function(mode = "preview", cache_dir = "source_cache") {
  source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)
  man <- utils::read.csv("data-raw/provenance/shared/us_pacific_ageing/sources.csv",
    stringsAsFactors = FALSE, colClasses = "character")
  ids <- man$assessment_id
  stopifnot(length(ids) == 9L, !anyDuplicated(ids))
  tables <- us_read_tables(ids, outputs = FALSE)
  marker <- "PFMC SS3 ageing key. "
  recover_one <- function(i) {
    info <- man[i, ]
    id <- info$assessment_id
    file <- file.path(cache_dir, info$file)
    stopifnot(file.size(file) == as.numeric(info$bytes))
    us_verify_file(file, info$sha256)
    original <- readLines(file, warn = FALSE)
    lines <- trimws(sub("#.*$", "", original))
    rows <- which(nzchar(lines))
    header <- grep("_N_ageerror_definitions", original, fixed = TRUE)
    stopifnot(length(header) == 1L, header == as.integer(info$start))
    n <- as.integer(lines[header])
    stopifnot(n == as.integer(info$n))
    matrix_lines <- rows[rows > header][seq_len(2L*n)]
    numbers <- function(j, count = -1L) scan(text = lines[j], nmax = count, quiet = TRUE)
    block <- vapply(matrix_lines, numbers, numeric(as.integer(info$nages)))
    age_rows <- rows[rows >= as.integer(info$first) & rows <= as.integer(info$end)]
    comps <- t(vapply(age_rows, numbers, numeric(9L), count = 9L))
    # Retain keys referenced by included, positive-year positive-fleet
    # observations. Negative signs in the data flag excluded compositions.
    active <- comps[,1] > 0 & comps[,3] > 0
    keys <- sort(unique(comps[active, 6]))
    stopifnot(nrow(comps) == as.integer(info$samples), sum(active) == as.integer(info$active),
      identical(paste(keys, collapse = "/"), info$keys), all(keys %in% seq_len(n)))
    # Independently compare every stored composition header, including
    # excluded rows. Rougheye has sex-specific identifiers for joint rows.
    x <- tables$inputs
    a <- x[x$assessment_id == id & grepl("frequency_at_age|proportion_at_age",x$measure),
           c("observation_id","year","age_error","sample_size")]
    obs <- unique(a)
    k <- if (id == "noaa_uswc_rougheye_blackspotted_2025") {
      as.integer(sub("^age:([0-9]+):.*$", "\\1", obs$observation_id))
    } else if (id == "noaa_pacific_coast_longnose_skate_2019") {
      as.integer(sub("^.*_", "", obs$observation_id)) +
        ifelse(grepl("_ghost_", obs$observation_id), sum(active), 0L)
    } else as.integer(sub("^.*[^0-9]([0-9]+)$", "\\1", obs$observation_id))
    stopifnot(!anyDuplicated(obs$observation_id), setequal(k,seq_len(nrow(comps))),
      all(as.numeric(obs$year) == abs(comps[k,1])), all(as.numeric(obs$age_error) == comps[k,6]),
      max(abs(as.numeric(obs$sample_size) - comps[k,9])) < 1e-5)
    do.call(rbind, lapply(keys, function(key) {
      cols <- c(2L*key-1L, 2L*key)
      mu <- block[, cols[1]]
      sd <- block[, cols[2]]
      stopifnot(all(is.finite(mu)), all(mu >= 0), all(is.finite(sd)), all(sd > 0))
      pos <- which(active & comps[,6] == key)
      note <- sprintf(paste("SS3 ageing definition %d, %d positive-year positive-fleet samples.",
        "Native fleets %s. True model age starts at 0. Values are mean age read and SD in years."),
        key, length(pos), paste(sort(unique(comps[pos,3])), collapse = ","))
      pacific_database_row("inputs", assessment_id = id, type = "biology",
        measure = rep(c("age_error_mean_age","ageing_error_sd"), each = nrow(block)),
        basis = rep(c("native_scale","age_error_sd"), each = nrow(block)),
        region = info$region, age = rep(seq_len(nrow(block))-1L, 2L), age_error = key,
        value = c(mu, sd), unit = "years", source_type = "native_model",
        source_reference = paste0(marker, info$url, " ", basename(info$file), " lines ",
          paste(matrix_lines[cols], collapse = " and ")), notes = note)
    }))
  }
  inputs <- do.call(rbind, lapply(seq_along(ids), recover_one))
  us_check_or_add(list(inputs = inputs), tables, marker, mode)
}

if (sys.nframe() == 0L) us_pacific_ageing(
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) "write" else "preview")

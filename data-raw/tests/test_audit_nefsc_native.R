# Run from the SAIO root with the original files in source_cache.
source("data-raw/scripts/shared/read_curation_database.R")
source("data-raw/scripts/shared/audit_values.R")
ids <- c("nefsc_pollock_5yz_2024", "nefsc_white_hake_2025",
         "noaa_acadian_redfish_gom_gb_2025", "nefsc_american_plaice_5yz_2022_run29f4")

read_runs <- function(ids) {
  read <- .saio_local_tables("database")$read
  tables <- c("inputs", "assumptions", "outputs")
  db <- lapply(setNames(tables, tables), read, ids = ids, id_column = "assessment_id")
  lapply(ids, function(id) lapply(db, function(z) subset(z, assessment_id == id)))
}
runs <- read_runs(ids)

folders <- file.path("source_cache", c("ck_nefsc_virens_5yz", "ck_nefsc_garmiii_tenuis_gom_gb",
                                       "noaa_acadian_redfish_gom_gb", "ck_nefsc_platessoides_5yz"), ids)
files <- c("2024_POK_UNIT_MOD_BaseASAPInput.dat", "RUN_005.DAT", "2025_RED_UNIT_MOD_BaseWHAMInput.DAT")
for (j in seq_along(files)) {
  d <- trimws(readLines(file.path(folders[j], files[j]), warn = FALSE))
  scalar <- function(label) as.numeric(d[match(paste("#", label), d) + 1L])
  years <- scalar("First Year") + seq_len(scalar("Number of Years")) - 1
  ages <- seq_len(scalar("Number of Ages"))
  i <- runs[[j]]$inputs
  o <- runs[[j]]$outputs
  at_age <- function(label, source = d) {
    start <- match(label, source)
    stopifnot(!is.na(start))
    x <- as.matrix(read.table(text = source[start + seq_along(years)]))
    rownames(x) <- years
    colnames(x) <- seq_len(ncol(x))
    x
  }
  check <- function(rows, matrix) {
    k <- cbind(match(rows$year, years), rows$age)
    if (all(is.na(rows$year))) {
      stopifnot(nrow(rows) == length(ages),
                all(matrix == rep(rows$value[order(rows$age)], each = length(years))))
    } else {
      stopifnot(!anyNA(k), nrow(rows) > 0, all(rows$value == matrix[k]))
    }
  }
  m <- at_age("# Natural Mortality")
  mat <- at_age("# Maturity")
  check(subset(i, type == "M"), m)
  check(subset(i, type == "maturity"), mat)
  check(subset(i, type == "catch_weight"), at_age("# Weight Matrix - 1"))
  w <- at_age("# Weight Matrix - 2")
  check(subset(i, type == "weight" & is.na(survey) & measure != "start_weight_at_age"), w)
  check(subset(i, measure == "start_weight_at_age"), at_age("# Weight Matrix - 3"))
  check(subset(i, type == "catch" & measure %in% c("landings_numbers_at_age", "numbers_at_age",
                                                "proportion_at_age")), at_age("# Fleet-1 Catch Data"))
  stopifnot(any(grepl(as.character(years[1]), runs[[j]]$assumptions$value)))
  if (j == 1) {
    check(subset(i, measure == "discard_numbers_at_age"), at_age("# Fleet-1 Discards Data"))
    output <- trimws(readLines(file.path(folders[j], "2024_POK_UNIT_MOD_BaseASAPOutput.rep")))
    n <- at_age("Population Numbers at the Start of the Year", output)
    f <- at_age("fleet 1 directed F at age", output) + at_age("fleet 1 Discard F at age", output)
    stopifnot(!nrow(audit_age_matrix(subset(o, measure == "numbers_at_age"), n)),
              !nrow(audit_age_matrix(subset(o, measure == "fishing_mortality_at_age"), f, 1e-10)))
  }
  if (j == 2) {
    pdf <- suppressMessages(pdftools::pdf_text(file.path(folders[j], "2025_HKW_UNIT_TAB_ALL.pdf")))
    lines <- trimws(unlist(strsplit(pdf, "\n")))
    raw <- grep("^(19|20)[0-9]{2} +[0-9,]+ +[0-9.]+ +[0-9.]+ +[0-9.]+ +[0-9,]+ +[0-9.]+$",
                lines, value = TRUE)
    start <- grep("^1963 +22,791", raw)
    tab <- as.matrix(read.table(text = gsub(",", "", raw[start + seq_along(years) - 1])))
    stopifnot(all(tab[, 1] == years))
    for (k in 1:3) {
      label <- c("SSB", "Fbar", "recruitment")[k]
      z <- subset(o, year %in% years & measure == label)
      x <- tab[match(z$year, years), 2 * k]
      cv <- tab[match(z$year, years), 2 * k + 1]
      stopifnot(nrow(z) == length(years), all(z$value == x), all(abs(z$se - x * cv) < 1e-8))
    }
  }
  if (j == 3) {
    html <- file.path(folders[j], "figures", "2025_RED_UNIT_FIG_BaseWHAMFiguresTables.html")
    tables <- rvest::html_elements(rvest::read_html(html), "table")
    captions <- rvest::html_text(rvest::html_element(tables, "caption"))
    series <- function(title) {
      tab <- rvest::html_table(tables[[grep(title, captions)]])
      x <- as.matrix(tab[match(years, tab[[1]]), -1])
      dimnames(x) <- list(years, ages)
      x
    }
    n <- series("Abundance at age")
    f <- series("Total fishing mortality at age in Trawl")
    fraction <- as.numeric(d[grep("^# Fraction of year that elapses prior to SSB", d) + 1L])
    ssb <- rowSums(n * w * mat * exp(-fraction * (m + f)))
    z <- subset(o, measure == "SSB")
    stopifnot(!nrow(audit_age_matrix(subset(o, measure == "numbers_at_age"), n)),
              !nrow(audit_age_matrix(subset(o, measure == "fishing_mortality_at_age"), f)),
              all(abs(z$value - ssb[as.character(z$year)]) < 1e-6))
  }
}

# American plaice. Use WHAM's original input, predictions and reported log SEs.
folder <- file.path(folders[4], "2022", "research_track")
d <- readRDS(file.path(folder, "WHAM_Run29F4_input.rds"))$data
model <- readRDS(file.path(folder, "WHAM_Run29F4_model.rds"))
i <- runs[[4]]$inputs
o <- runs[[4]]$outputs
verify <- function(rows, m) {
  dimnames(m) <- list(1980:2019, 1:11)
  stopifnot(!nrow(audit_age_matrix(rows, m, tolerance = 1e-7)))
}
verify(subset(i, type == "catch" & measure == "proportion_at_age"), d$catch_paa[1, , ])
verify(subset(i, type == "catch_weight"), d$waa[1, , ])
verify(subset(i, type == "weight" & is.na(survey)), d$waa[2, , ])
verify(subset(o, measure == "numbers_at_age"), model$rep$NAA)
verify(subset(o, measure == "fishing_mortality_at_age"), model$rep$FAA[, 1, ])
ssb <- subset(o, measure == "SSB")
k <- match(ssb$year, 1980:2019)
log_se <- model$sdrep$sd[names(model$sdrep$value) == "log_SSB"]
stopifnot(nrow(ssb) == 40, all(abs(ssb$value - model$rep$SSB[k]) < 1e-7),
          all(abs(ssb$se - ssb$value * log_se[k]) < 1e-7),
          any(grepl("Run29F4", runs[[4]]$assumptions$value)))
message("Four Northeast US assessments checked against native data and reports.")

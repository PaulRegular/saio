# R21v3 only. Never import the unused age-error definitions from its SS data file.
source("data-raw/scripts/shared/pacific_tables.R", local = TRUE)

bc_pop_native_additions <- function(cache = "source_cache/dfo_pop_bc/dfo_pop_bc_2023") {
  sha <- function(name, expected) {
    path <- file.path(cache, name)
    con <- file(path, "rb")
    on.exit(close(con))
    stopifnot(as.character(openssl::sha256(con)) == expected)
    path
  }
  id <- "dfo_pop_bc_2023"
  root <- "https://raw.githubusercontent.com/pbs-software/pbs-synth/16f1d4368ad7d3e854219ca1c2d9d6353252c861/models/"
  native <- paste0(root, "input/2023/POP/CST/Base/R21v3/21.01/data.21.01.ss")
  dat <- readLines(sha("native/data.21.01.ss",
    "44f9c02bb0464b902ec5e102cb90e18f8e6546ab3705b3cffb0230e8491e076c"))
  # Count the two-sex observations using the native 9+120 field layout.
  records <- strsplit(trimws(sub("#.*", "", dat)), "[[:space:]]+")
  comp <- do.call(rbind, records[lengths(records) == 129L])
  stopifnot(tail(comp[,1],1) == "-9999")
  comp <- comp[comp[,1] != "-9999", , drop = FALSE]
  stopifnot(nrow(comp) == 143, all(comp[,4] == "3"), all(comp[,6] == "3"),
            setequal(as.integer(comp[,3]), 1:8))
  ae <- function(label) {
    line <- grep(paste0("#_af_ae3_", label, "$"), trimws(dat), value = TRUE)
    stopifnot(length(line) == 1L)
    scan(text = line, comment.char = "#", quiet = TRUE)
  }
  mean_age <- ae("age")
  sd_age <- ae("loess_sd_len")
  stopifnot(identical(mean_age, 0:60 + .5), length(sd_age) == 61L, all(sd_age > 0))
  inputs <- pacific_database_row("inputs", assessment_id = id, type = "biology",
    measure = rep(c("age_error_mean_age", "ageing_error_sd"), each = 61),
    basis = rep(c("native_scale", "age_error_sd"), each = 61), age_error = 3L,
    age = rep(0:60, 2), region = "BC coast", value = c(mean_age, sd_age), unit = "years",
    source_type = "native_model", source_reference = paste(native, "#_af_ae3_age and #_af_ae3_loess_sd_len"),
    notes = "SS3 definition 3 shared across sexes and areas for all 143 fishery and survey age samples. True age 0 to 60+. Only the active age-reading mean and SD vectors are retained.")

  regional <- c("3CD" = "9bb71f15152fa9b92c24b347b37dfe4c93d876f87e6c3b847d261f886a8544c9",
                "5ABC" = "09b10177aba12cd6b30b8745e8b1de15a89ba5c4c3071ad8a4f056ef16bb22a6",
                "5DE" = "434487e2b79148dd6d99b39f5d1d26168b37bf2d711b494c945b988b02c8c4a0")
  # Uprev is the midyear ratio of catch to vulnerable biomass. Fprev is
  # explicitly defined as -log(1-Uprev) in the matching reporting code.
  rows <- function(area, z, source, ref) {
    lookup <- c(B0 = "unfished_spawning_biomass", BcurrB0 = "SSB_ratio_to_B0",
      Fprev = "fishing_mortality_summary", Uprev = "exploitation_rate", MSY = "msy",
      Bmsy = "Bmsy", BcurrBmsy = "SSB_ratio_to_SSBMSY", Fmsy = "Fmsy",
      Umsy = "maximum_sustainable_yield_rate", LRP = "LRP", USR = "USR")
    year <- c(B0=NA_integer_, BcurrB0=2024L, Fprev=2023L, Uprev=2023L, MSY=2024L,
              Bmsy=2024L, BcurrBmsy=2024L, Fmsy=2024L, Umsy=2024L, LRP=2024L, USR=2024L)
    detail <- c(B0="Unfished equilibrium spawning biomass.",
      BcurrB0="January 2024 relative to initial spawning biomass.",
      Fprev="Reported -log(1-Uprev). No age dimension.",
      Uprev="Midyear catch relative to vulnerable biomass.", MSY="MSY in tonnes.",
      Bmsy="Female spawning biomass at MSY.", BcurrBmsy="January 2024 spawning biomass relative to BMSY.",
      Fmsy="Source F at MSY.", Umsy="Equilibrium exploitation rate at MSY.",
      LRP="0.4 BMSY.", USR="0.8 BMSY.")
    fields <- intersect(names(lookup), colnames(z))
    x <- as.matrix(z[,fields,drop=FALSE])
    is_b <- fields %in% c("B0","BcurrB0","Bmsy","BcurrBmsy","LRP","USR")
    units <- ifelse(fields %in% c("Fprev","Fmsy"), "per year",
               ifelse(fields %in% c("Uprev","Umsy"), "proportion",
                 ifelse(fields %in% c("BcurrB0","BcurrBmsy"), "ratio", "t")))
    pacific_database_row("outputs", assessment_id = id,
      type = ifelse(is_b, "biomass", ifelse(fields == "MSY", "management", "mortality")),
      measure = unname(lookup[fields]), region = area, sex = ifelse(is_b, "female", "combined"),
      year = unname(year[fields]), scenario = "R21v3", value = unname(x[2,]),
      lwr = unname(x[1,]), upr = unname(x[3,]), unit = units,
      source_type = source, source_reference = ref,
      notes = paste("R21v3 posterior median and 90% credible limits (5%, 95%).",
                    unname(detail[fields]),
                    ifelse(is_b, "Published biomass convention. Native reproductive definition unresolved.", ""),
                    ifelse(fields %in% c("MSY","Bmsy","Fmsy","Umsy","LRP","USR"),
                           "Year denotes the assessment boundary.", "")))
  }
  areas <- lapply(names(regional), function(area) {
    name <- paste0("subarea", area, ".csv")
    z <- read.csv(sha(file.path("reporting", name), regional[[area]]), row.names = 1)
    stopifnot(identical(rownames(z), c("5%", "25%", "50%", "75%", "95%")),
              max(abs(z$Fprev + log1p(-z$Uprev))) < 1e-5)
    rows(area, z[c(1,3,5),], "official_machine_readable", paste0(root, "sweave/2023/POP/WP/", name))
  })
  # Printed p. 228. Use the report's coastwide quantiles directly.
  pdf <- sha("assessment_2023_waves.pdf",
             "aabd6ad4f3678b8fb46b74c535b8b8161352a758f7ff98b7c5ff96ec51a866ad")
  page <- pdftools::pdf_text(pdf)[235]
  lines <- trimws(strsplit(gsub(",", "", page), "\n", fixed = TRUE)[[1]])
  stopifnot(any(grepl("Table F.5.", lines, fixed = TRUE)))
  labels <- c(B0="B0", BcurrB0="B2024/B0", Uprev="u2023", MSY="MSY", Bmsy="BMSY",
              LRP="0.4BMSY", USR="0.8BMSY", BcurrBmsy="B2024/BMSY", Umsy="uMSY")
  fields <- strsplit(lines, "[[:space:]]+")
  key <- vapply(fields, function(z) paste(head(z,-5), collapse = ""), character(1))
  coast <- vapply(labels, function(label) {
    x <- fields[[match(label,key)]]
    as.numeric(tail(x,5)[c(1,3,5)])
  }, numeric(3))
  stopifnot(!anyNA(coast), coast[2,"B0"] == 106054, coast[2,"Uprev"] == .02749)
  cw <- rows("BC coast", coast, "official_table",
             "https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41282565.pdf Table F.5, p. 228")
  list(inputs = inputs, outputs = rbind(cw, do.call(rbind, areas)))
}

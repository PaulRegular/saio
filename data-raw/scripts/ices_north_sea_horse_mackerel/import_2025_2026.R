# Keep the two SAM runs separate even where the same biological schedule is used.
source("data-raw/scripts/shared/ices_pelagic_updates.R")
horse_run <- function(year) {
  latest <- year == 2026
  revision <- if (latest) "cdf17a5fae2933feffa0f94146ecb1e8327132b0" else "634ee15d9127bd2ab27b82891134a6097d92f85d"
  r <- pelagic_run("ices_north_sea_horse_mackerel", year, "hom.27.4bc7d", "Horse mackerel",
    "ICES 4.b, 4.c and 7.d", "Southern and central North Sea and eastern English Channel",
    "WGWIDE", "SAM", if (latest) "FLSAM run (b)" else "FLSAM benchmark configuration",
    2024, 2002, year - 1L, 1, "2-8", if (latest) 25921 else 21136,
    if (latest) "33882730.v1" else "30233824.v3", revision, "https://doi.org/10.17895/ices.pub.25002482.v2")
  input <- r$input
  a <- r$assumption
  yr <- 2002:(year - 1L)
  # Read literal vectors from that year's TAF script without running upstream code.
  data <- readLines(r$paths[["data.R"]], warn = FALSE)
  vector_at <- function(pattern) {
    x <- grep(pattern, trimws(gsub("[[:space:]]+", " ", data)), value = TRUE)
    stopifnot(length(x) == 1L)
    scan(text = sub(".*?c\\(([^)]*)\\).*", "\\1", x, perl = TRUE), sep = ",", quiet = TRUE)
  }
  M <- vector_at("^natmort_WHOM +<-")
  mat <- vector_at("^mat +<-")
  cpue <- vector_at("^Estimate = c")
  stopifnot(length(M) == 16L, length(mat) == 16L, length(cpue) == year - 2017)
  src <- paste("ICES TAF", year, "data.R")
  model <- paste("ICES TAF", year, if (latest) "model_final.R" else "model_main.R")
  note <- "Published age grid before trimming age 0 and forming 14+. Last age 15+."
  inputs <- rbind(
    input("M", "natural_mortality_at_age", "per_year", NA, 0:15, M, "yr-1",
          paste(src, "natmort_WHOM"), source = "native_model", notes = note),
    input("maturity", "maturity_at_age", "proportion", NA, 0:15, mat, "proportion",
          paste(src, "mat"), source = "native_model", notes = note),
    input("index", "relative_biomass_index", "index_scale", 2017:(year-1), NA, cpue,
          "standardized catch/week", paste(src, "com_CPUE$Estimate"), survey = "PFA",
          time = 1/12, source = "native_model", notes = "Exploitable biomass. No directed fishery in 2025."),
    input("catch", "landings_biomass", "biomass", yr, NA, r$series("Landings")[seq_along(yr)],
          "t", r$sag, "Total", source = "official_machine_readable"),
    input("catch", "discard_biomass", "biomass", yr, NA, r$series("Discards")[seq_along(yr)],
          "t", r$sag, "Total", source = "official_machine_readable"))
  outputs <- rbind(
    r$estimate("Recruitment", "recruitment", "recruitment", "thousand fish", 1),
    r$estimate("StockSize", "biomass", "SSB", "t"),
    r$estimate("FishingPressure", "mortality", "Fbar", "yr-1", ages = "2-8"))
  if (!latest) {
    matrix_page <- function(page) {
      x <- r$lines(page)
      stopifnot(identical(as.integer(grep("^20[0-9]{2}$", x, value = TRUE)), yr))
      m <- as.matrix(read.table(text = grep("^[0-9]{1,2}[+]? ", x, value = TRUE)))
      stopifnot(identical(m[,1], c(as.character(0:14), "15+")), ncol(m) == 24)
      as.numeric(m[, -1])
    }
    ibts <- grep("^20[0-9]{2} ", r$lines(55:56), value = TRUE)[seq_along(yr)]
    surveys <- read.table(text = ibts, fill = TRUE, col.names = c("year","value","low","high","cpue"))
    stopifnot(identical(surveys$year, yr), surveys$cpue[16] == 494.4, cpue[1] == 494.2,
              all(surveys$cpue[17:23] == cpue[-1]))
    y <- rep(yr, each = 16)
    age <- rep(0:15, length(yr))
    inputs <- rbind(inputs,
      input("catch", "numbers_at_age", "numbers", y, age, matrix_page(47), "million fish",
            r$ref("6.4.1"), "Total", notes = paste(note, "Printed zeros retained. TAF excludes exact zero catches.")),
      input("catch_weight", "weight_at_age", "kg_per_fish", y, age, matrix_page(52), "kg/fish",
            r$ref("6.4.3"), "Total", notes = paste(note, "Model uses catch weights for stock after grouping.")),
      input("index", "spawning_output_index", "biomass", yr, NA, surveys$value, "t",
            r$ref("6.5.1"), survey = "NS-IBTS + FR-CGFS",
            notes = paste("Joint SSB index. 95% limits", surveys$low, "to", surveys$high, "t.")))
    for (j in 1:2) outputs <- rbind(outputs,
      r$output("catchability", "q", NA, NA, c(.12, .03)[j], "ratio", r$ref("6.7.1"),
               survey = c("NS-IBTS + FR-CGFS", "PFA")[j], low = c(.07, .02)[j], high = c(.20, .06)[j],
               notes = "Bounds ordered by value. Reversed column labels in the report. SD scale unresolved."))
  }
  assumptions <- rbind(
    a("population","structure","Annual SAM from 2002, ages 1-14+. All Division 7.d catches included.",model),
    a("recruitment","process","Random walk, age 1. Process errors on abundance through 14+.",paste("WGWIDE",year,"6.7.1")),
    a("F","process","Correlated age random walks (cor.F = 2). Shared state from 11+, Fbar 2-8.",model),
    a("F","variance_groups",if (latest) "1-2, 3-5, 6-9, 10-14+" else "1-2, 3-14+",model),
    a("catch","variance_groups",if (latest) "1, 2-5, 6-9, 10-14+" else "1, 2-7, 8-10, 11-14+",model),
    a("catch","weights","catch.vars residual 0.5 in 2002, otherwise 1. Exact zero numbers converted to missing before grouping.",model),
    a("M","schedule","Fixed western horse mackerel M and maturity before age grouping.",src),
    a("biology","stock_weight","Stock weights equal catch weights after forming 14+.",model),
    a("biology","spawning","0.25 of both annual F and M before spawning.",model),
    a("index","SSB","Joint NS-IBTS Q3 and FR-CGFS Q4. FLIndex interval 0.6 to 0.8.",src,"NS-IBTS + FR-CGFS"),
    a("index","CPUE","Exploitable biomass index. Both timing endpoints 1/12.",src,"PFA"))
  c(r[c("stocks","assessments")],list(assumptions = assumptions, inputs = inputs, outputs = outputs))
}
added <- pelagic_records(horse_run(2026L), horse_run(2025L))

# Read from the SAIO root after reconstructing Model 24.0 as described in the stock review.
# Source this file and call goa_biology() to inspect or stage the rows without writing.
goa_biology <- function() {
  id <- "afsc_cod_goa_2026"
  report <- "https://meetings.npfmc.org/CommentReview/DownloadFile?fileName=C1+GOA+Pcod+Assessment.pdf&p=f00593eb-12f5-458c-842e-a5cdd45306bb.pdf"
  model <- "https://github.com/afsc-assessments/goapcod/blob/e632807e4947686c16caf99b864bfe8466f8dbca/docs/2025_Assessment/January_Model/model_files/M24.0_SS3_files.zip"
  par_url <- "https://github.com/pete-hulson/goa_pcod/blob/facf41573f9a0b609d0096611bc9302aaab43abe/2025/mgmt/24.0/ss3.par"
  cache <- file.path("source_cache", "afsc_cod_goa", id)
  run <- file.path(cache, "model24_0_native_report_reconstruction")
  manifest <- read.csv(file.path("data-raw/provenance", id, "sources.csv"))
  files <- c("M24.0_SS3_files.zip", "source_ss3.par", file.path(basename(run),
    c("Model24_0.ctl", "Report.sso", "wtatage.ss_new")))
  for (name in files) {
    expected <- manifest$sha256[match(name, manifest$file)]
    con <- file(file.path(cache, name), "rb")
    actual <- tryCatch(openssl::sha256(con), finally = close(con))
    stopifnot(tolower(expected) == as.character(actual))
  }

  # The table labels the two length parameters as beginning-year ages 1 and 10.
  # SS3 actually uses age 1.5 and asymptotic length.
  ctl <- readLines(file.path(run, "Model24_0.ctl"))
  stopifnot(grepl("^1[.]5 +#", ctl[41]), grepl("^999 +#", ctl[42]),
    grepl("^2 +#_CV_Growth_Pattern", ctl[47]), grepl("^1 +#_First_Mature_Age", ctl[49]))
  values <- c(17.64, 99.46, 0.19, 4.01, 9.1)
  sso <- readLines(file.path(run, "Report.sso"), warn = FALSE)
  parameters <- c("L_at_Amin", "L_at_Amax", "VonBert_K", "SD_young", "SD_old")
  raw <- vapply(parameters, function(x) {
    line <- grep(paste0("^[0-9]+ ", x, "_Fem_GP_1 "), sso, value = TRUE)
    stopifnot(length(line) == 1L)
    as.numeric(strsplit(line, " +")[[1]][3])
  }, numeric(1))
  stopifnot(all(round(raw, 2) == values))

  growth <- data.frame(
    assessment_id = id, type = "parameter",
    measure = c("length_at_age_1_5_parameter", "asymptotic_length", "growth_rate",
                "growth_sd_young", "growth_sd_old"),
    fleet = "", survey = "", sex = "combined", region = "", season = "",
    year = NA_integer_, age = NA_integer_, age_group = "", value = values,
    se = c(0.303, 0.015, 0.002, 0.182, 0.347), lwr = NA_real_, upr = NA_real_,
    unit = c("cm", "cm", "per year", "cm", "cm"), source_type = "official_table",
    source_reference = paste(report, "Table 2.6", model, "Model24_0.ctl lines 40-47", sep = "; "),
    notes = paste("Published estimate and SD.", c(
      "Labelled beginning-year age 1. L1 is mean length at age 1.5.",
      "Labelled beginning-year age 10. L2 is asymptotic length (control age 999).",
      "Von Bertalanffy growth rate K.",
      "Labelled age 1. Young endpoint SD of length as a function of mean length.",
      "Labelled age 10. Old endpoint SD of length as a function of mean length."
    )), scenario = ""
  )
  assumptions <- data.frame(
    assessment_id = id, component = "biology",
    fleet = "", survey = "", sex = "", region = "", season = "",
    setting = c("growth_model", "growth_variability", "spawning_output"),
    value = c(
      "Von Bertalanffy with L1 at age 1.5 and L2 as asymptotic length",
      "Standard deviation is a function of mean length at age",
      "Female SSB is half the January sum of numbers times maturity-fecundity weight"
    ),
    source_reference = paste(model, "Model24_0.ctl lines 40-69", report, "Table 2.7", sep = "; "),
    notes = c(
      "GrowthModel 1. Linear growth before age 1.5. Age 999 selects Linf. Age 10 is the plus group.",
      "CV_Growth_Pattern 2. The young and old estimates are SDs, not CVs.",
      "Age 1 is the first mature age. Fecundity equals weight at length. The single-sex model represents both sexes."
    )
  )

  # These are generated SS3 outputs. The model uses parametric growth and
  # maturity, with empirical weight-at-age input disabled.
  w <- read.table(file.path(run, "wtatage.ss_new"), skip = 8)
  w <- w[w$V1 %in% 1977:2025, ]
  stopifnot(ncol(w) == 17L, all(w[2:5] == 1),
    all(table(w$V1, w$V6) == 1L), setequal(w$V6, -2:7), setequal(w$V1, 1977:2025),
    all(is.finite(as.matrix(w[7:17]))), all(w[7:17] >= 0))
  fleets <- c("Trawl fishery", "Longline and jig fishery", "Pot fishery")
  surveys <- c("NMFS bottom-trawl survey", "NMFS longline survey", "ADFG", "Seine")
  ss3_names <- c("FshTrawl", "FshLL", "FshPot", "Srv", "LLSrv", "ADFG", "Seine")
  codes <- w$V6 + 3L
  weights <- data.frame(
    assessment_id = id, type = "biology",
    measure = c("maturity_fecundity_at_age", "midyear_weight_at_age", "weight_at_age",
      rep("catch_weight_at_age", 3), rep("survey_weight_at_age", 4))[codes],
    fleet = c(rep("", 3), fleets, rep("", 4))[codes],
    survey = c(rep("", 6), surveys)[codes], sex = "combined", region = "", season = "",
    year = w$V1, age = NA_integer_, age_group = "", value = NA_real_,
    se = NA_real_, lwr = NA_real_, upr = NA_real_, unit = "kg per fish",
    source_type = "native_model",
    source_reference = paste("SS3 3.30.22.1 wtatage.ss_new, fleet", w$V6,
      "from", model, "and", par_url),
    notes = c(
      "January maturity times fecundity before the female fraction. First mature age 1.",
      "Midyear population weight.", "Beginning-of-year population weight.",
      paste(ss3_names[1:3], "selected fishery weight."),
      paste(ss3_names[4:5], "selected survey weight."),
      paste(ss3_names[6:7], "reported survey weight. No active index observations.")
    )[codes], scenario = ""
  )
  weights <- weights[rep(seq_len(nrow(w)), each = 11), ]
  weights$age <- rep(0:10, times = nrow(w))
  weights$age_group[weights$age == 10] <- "10+"
  weights$value <- as.numeric(t(as.matrix(w[7:17])))
  list(outputs = rbind(growth, weights), assumptions = assumptions)
}

# Fresh import following the original observation importer.
if (sys.nframe() == 0L) {
  rows <- goa_biology()
  source("data-raw/scripts/shared/read_curation_database.R")
  old <- read_database("database", assessment_id = "afsc_cod_goa_2026",
                       tables = c("outputs", "assumptions"))
  stopifnot(!any(old$outputs$measure %in% rows$outputs$measure),
            !any(old$assumptions$setting %in% rows$assumptions$setting))
  for (table in names(rows)) {
    write.table(rows[[table]][names(old[[table]])], file.path("database", paste0(table, ".csv")),
      sep = ",", row.names = FALSE, col.names = FALSE, append = TRUE, na = "")
  }
}

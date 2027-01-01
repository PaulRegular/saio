# Independent checks against ASMFC 2026 Section B tables and figure labels.
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
ids <- paste0("asmfc_atlantic_croaker_", c("north", "south"), "_2026")
assessments <- read("assessments", ids, "assessment_id")
assumptions <- read("assumptions", ids, "assessment_id")
inputs <- read("inputs", ids, "assessment_id")
outputs <- read("outputs", ids, "assessment_id")
years <- 1990:2024
stopifnot(nrow(assessments) == 2L, all(assessments$is_current), all(assessments$is_applied),
          all(assessments$terminal_year == 2024), all(assessments$model_version == "3.30.24.1"),
          all(assessments$inputs_status == "partial"), all(assessments$outputs_status == "partial"),
          all(assessments$assumptions_status == "partial"))

for (id in ids) {
  north <- id == ids[1]
  i <- subset(inputs, assessment_id == id)
  o <- subset(outputs, assessment_id == id)
  a <- subset(assumptions, assessment_id == id)
  shrimp <- subset(i, fleet == "Bycatch")
  shrimp <- shrimp[order(shrimp$year), ]
  # Tables 27-28 bold columns and section 4.1.2.3.2 medians across the hindcast.
  stopifnot(all(shrimp$unit == "million fish"), nrow(shrimp) == 35L, all(shrimp$year == years),
    all(shrimp$value[c(1, 18, 19, 35)] == if (north) c(258, 79, 228, 247) else c(332, 75, 256, 234)),
    abs(median(shrimp$value[1:6]) - if (north) 211 else 266) <= 0.5,
    abs(median(shrimp$value[7:18]) - if (north) 78 else 125) <= 0.5)
  m <- subset(i, type == "M")
  stopifnot(nrow(m) == 1L, m$age == 2L, m$value == if (north) 0.594 else 0.809,
            a$value[a$setting == "plus_group"] == if (north) "10" else "unknown",
            !any(i$measure %in% c("numbers_at_age", "weight_at_age", "maturity_at_age")))
  # Tables 53-54 and 61-62. SSB ratios are three-year means, not annual status.
  n <- subset(o, measure == "numbers_at_age")
  N <- xtabs(value ~ year + age, n)
  r <- subset(o, measure == "recruitment")
  ssb <- subset(o, measure == "SSB")
  status <- subset(o, measure == "SSB_ratio_to_threshold")
  rel <- as.numeric(stats::filter(ssb$value[order(ssb$year)], rep(1 / 3, 3), sides = 1))
  rel <- rel[3:35] / if (north) 32104 else 7031.70
  stopifnot(all(n$unit == "thousand fish"), all(ssb$unit == "metric tons"), all(ssb$sex == "female"),
            all(ssb$lwr <= ssb$value & ssb$upr >= ssb$value),
            all(as.integer(rownames(N)) == years), ncol(N) == if (north) 11L else 6L,
            all(N[, "0"] == r$value[order(r$year)]), all(r$age == 0),
            all(sort(status$year) == 1992:2024),
            max(abs(rel - status$value[order(status$year)])) < if (north) 0.00053 else 0.005)
  if (north) {
    total <- subset(o, measure == "total_numbers")
    stopifnot(N["1993", "0"] == 5879230, N["2024", "10"] == 12.1,
              max(abs(rowSums(N) - total$value[order(total$year)])) <= 2,
              ssb$value[ssb$year == 1996] == 233796, ssb$value[ssb$year == 2024] == 13249,
              ssb$upr[ssb$year == 2024] == 13251, all(grepl("Suspect", ssb$notes)))
    # Tables 17, 18, 23, 29, 30, 33-36 and 46. Missing discard estimates and survey years.
    stopifnot(subset(i, measure == "landings_biomass" & year == 2024 & unit == "lb")$value == 724594,
      subset(i, region == "Virginia" & year == 1994)$value == 393.7,
      subset(i, observation_id == "gill_net" & year == 2001)$value == 145267,
      subset(i, observation_id == "trawl" & year == 2013)$value == 108182,
      is.na(subset(i, observation_id == "trawl" & year == 2020)$value),
      subset(i, observation_id == "trawl" & year == 2023)$value == 0,
      subset(i, measure == "landings_numbers" & year == 2024)$value == 2.27,
      subset(i, measure == "catch_cv" & year == 2024 & partition == 2)$value == 0.13,
      subset(i, survey == "NEAMAP" & year == 2024 & measure == "log_index_sd")$value == 0.34,
      subset(i, survey == "ChesMMAP" & year == 2002 & measure == "relative_abundance_index")$value == 88704.27,
      subset(i, survey == "NC_P195_YOY" & year == 1990 & measure == "recruitment_index")$value == 300.73)
    trawl <- subset(i, survey == "NEFSC" & measure == "relative_abundance_index")
    vims <- subset(i, survey == "VIMS_YOY")
    stopifnot(nrow(trawl) == 35L, setequal(trawl$year[is.na(trawl$value)], c(2017L, 2020L)),
      all(abs(trawl$sampling_time - 10.5 / 12) < 1e-10), trawl$value[trawl$year == 2024] == 339257410,
      nrow(vims) == 35L, all(vims$source_type == "digitized"),
      vims$year[which.max(vims$value)] == 2012, vims$year[which.min(vims$value)] == 1996,
      abs(log(vims$value[vims$year == 2024]) - 1.52) < 0.03,
      abs(vims$value[vims$year == 2024] / max(vims$value) - 180 / 202) < 0.03)
  } else {
    stopifnot(N["2024", "0"] == 1039630, N["2024", "5"] == 20606.5,
              abs(sum(N["2020", ]) / 1e6 - 1.72) < 0.005,
              ssb$value[ssb$year == 2024] == 30816.60, ssb$lwr[ssb$year == 2024] == 29504.52,
              subset(o, measure == "Fbar" & year == 2024)$value == 0.010)
    # Tables 17, 29-30, 37-40 and Figures 166-167. Preserve each region and summer cutoff.
    summer <- subset(i, survey == "SEAMAP_summer")
    sc <- subset(i, survey == "SC_YOY" & measure == "recruitment_index")
    stopifnot(all(summer$sampling_time == 0.5), max(summer$year) == 2022,
      is.na(summer$value[summer$year == 2020]), summer$value[summer$year == 2022] == 344813,
      all(sc$sampling_time == 0.25), setequal(sc$year, setdiff(2011:2024, 2020)),
      sc$value[sc$year == 2024] == 1022.61, subset(i, survey == "GA_YOY" & year == 2003)$value == 283254.4,
      subset(i, fleet == "Commercial_FL" & year == 1990)$value == 104401,
      subset(i, fleet == "Recreational_NC_GA" & year == 2024 & measure == "discard_numbers")$value == 13.65,
      subset(i, fleet == "Recreational_FL" & year == 2024 & measure == "catch_cv" & partition == 1)$value == 0.28)
    f <- subset(o, measure == "fishing_mortality_intensity")
    stopifnot(nrow(f) == 105L, length(unique(f$fleet)) == 3L,
      subset(f, fleet == "Bycatch" & year == 1995)$value == 3.212,
      subset(f, fleet == "Recreational_FL" & year == 1990)$se == 0.045)
  }
}

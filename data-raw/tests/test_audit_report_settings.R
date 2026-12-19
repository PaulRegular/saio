# Additional SAM settings transcribed from the identified source fields or
# tables. Run at the SAIO root. This test reads only the assumptions table.
local({
  a <- read.csv("database/assumptions.csv", colClasses = "character", check.names = FALSE)
  check <- function(id, ...) {
    expected <- list(...)
    for (key in names(expected)) {
      v <- a$value[which(a$assessment_id == id & a$setting == key)]
      if (!identical(v, expected[[key]])) stop(id, " has a missing, duplicate or unexpected ", key)
    }
  }

  # ICES SAG XML RecruitmentAge and FAge/Fage metadata.
  check("ices_herring_norwegian_spring_2026", # SAG 25912
    recruitment_age = "2", Fbar_ages = "5-12+")
  check("ices_plaice_english_channel_7d_2026", # SAG 22484
    recruitment_age = "1", Fbar_ages = "3-6")
  check("ices_ling_faroe_5b_2026", recruitment_age = "3") # SAG 23735
  check("ices_whg_27_7b_ce_k_2026", recruitment_age = "0") # SAG 23780

  # MFRI 2026 technical reports, natural mortality and stock summaries.
  check("ices_haddock_iceland_2026", # Age also shown in the advice recruitment plot.
    recruitment_age = "Recruitment at age 1", natural_mortality = "Fixed M=0.2 per year for all ages")
  check("ices_herring_iceland_summer_2026", # Figures 11 and 19, SAG 22455
    recruitment_age = "2", Fbar_ages = "5-10", baseline = "0.1 per year plus infection mortality")
  check("ices_saithe_iceland_2026", # SAG 22624
    recruitment_age = "Age 3", natural_mortality = "Fixed at 0.2 per year for all assessment ages")
  check("ices_atlantic_wolffish_iceland_2026",
    recruitment_age = "4", natural_mortality = "Fixed M=0.15 per year for all age groups")

  # WGCSE 2026 Table 8.16 and chapter 22 Fbar definition, WGNSSK chapter 17.
  check("ices_haddock_rockall_2026",
    age_structure = "Ages 1-8+, with age 8 as the plus group; assessment years 1991-2025")
  check("ices_sole_celtic_7fg_2026", fbar_ages = "3-8")
  check("ices_sole_eastern_channel_7d_2026", model_age_range = "1-11+", Fbar_ages = "3-7")

  # AFWG 2026 section 2.2, HAWG 2020 Table 4.6.10 and HAWG 2026 Table 8.7.1.1.
  check("ices_cod_northern_coastal_2026",
    age_range = "Ages 2-10+, with age 10 as the plus group", F_age_sharing = "F states at ages 7-9 are shared")
  check("ices_herring_west_scotland_ireland_2020",
    age_range = "Ages 1-9; age 9 is a plus group; modeled years 1957-2019")
  check("ices_her_27_nirs_2026", recruitment_age = "1 winter ring", Fbar_ages = "2-4 winter rings")

  # WGBFAS 2026 section 2.3 retains the inter-benchmark commercial data weight.
  check("ices_cod_western_baltic_2026", commercial_data_weighting = paste(
    "Commercial data reliability downscaled to 1/10 relative to surveys;",
    "exact likelihood encoding unknown"))

  # NWWG 2026 Northwest Greenland inshore and West Greenland offshore cod,
  # assessment period in the respective report extracts on PDF pages 3 and 4.
  check("ices_cod_west_greenland_inshore_2026", model_years = "2000-2025")
  check("ices_cod_west_greenland_offshore_2026", model_years = "2000-2025")
  cat("Published SAM settings checked for 17 assessments.\n")
})

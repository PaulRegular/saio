id <- "mpi_hake_chatham_rise_2020"
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables(Sys.getenv("SAIO_TEST_DATABASE", "database"))$read
assessment <- read("assessments", id, "assessment_id")
inputs <- read("inputs", id, "assessment_id")
outputs <- read("outputs", id, "assessment_id")
settings <- read("assumptions", id, "assessment_id")
stopifnot(nrow(assessment) == 1, assessment$inputs_status == "partial", assessment$outputs_status == "partial")

stopifnot(assessment$terminal_year == 2020, assessment$model_version == "2.30")
land <- subset(inputs, measure == "total_biomass")
totals <- tapply(land$value, land$year, sum)
stopifnot(nrow(land) == 92L, all(land$unit == "tonnes"), all(land$year_basis == "model_year"),
          unname(totals[c("1975","1999","2005","2020")]) == c(191,4508,4019,436),
          land$value[land$year == 2020 & land$fleet == "West"] == 286,
          all(grepl("Assumed", land$notes[land$year == 2020])))
survey <- subset(inputs, measure == "relative_biomass_index")
cv <- subset(inputs, measure == "biomass_index_cv")
stopifnot(identical(survey$year, cv$year), setequal(survey$year,c(1992:2014,2016,2018,2020)),
          all(is.na(survey$sampling_time)), survey$value[c(1,12,25,26)] == c(4180,890,1660,1037),
          cv$value[c(1,12,25,26)] == c(.15,.16,.34,.20),
          any(grepl("100% of step 1", settings$value, fixed = TRUE)))
m <- subset(inputs, type == "maturity")
stopifnot(m$age == 2:13, m$value[c(1,5,12)] == c(.02,.5,1),
          all(subset(inputs, type == "M")$value == .19))
p <- subset(inputs, measure == "proportion_at_age")
stopifnot(all(p$source_type == "digitized"), all(p$age %in% 3:19), all(p$value > 0),
          length(unique(p$observation_id)) == 54, max(tapply(p$value,p$observation_id,sum)) < 1,
          all(grepl("Incomplete",p$notes)))
bar <- function(panel, age, expected) {
  d <- p[p$observation_id == panel, ]
  v <- d$value[match(age,d$age)]
  stopifnot(all(abs(v - expected) <= .02))
}
# Independent pooled counts from Table 7 in FAR 2019/12 and 2021/15.
# Comparison only. These use all reported ages, with age 2 also present in 2020.
bar("B1_2018", c(7,8,12,13,14,15), c(20818,40162,18077,15559,14709,13015) / 280224)
bar("B1_2020", c(5,6,8,9), c(6566,30592,33990,31777) / 182795)
bar("B1_2005",3,.44)
bar("B3_2015",5,.30)
bar("B6_1995",3,.34)
s <- subset(outputs, measure == "SSB")
stopifnot(s$year == 1975:2020, all(s$unit == "tonnes"),
          all(s$source_type[1:45] == "digitized"), s$source_type[46] == "official_table",
          abs(s$value[1] - 32838) < 400, s$year[which.max(s$value)] == 1989,
          s$year[which.min(s$value)] == 2006, s$value[46] == 18150,
          s$lwr[46] == 13204, s$upr[46] == 27258,
          outputs$value[outputs$measure == "SSB_ratio_to_B0"] == 55.1)
message("Chatham Rise hake source checks passed.")

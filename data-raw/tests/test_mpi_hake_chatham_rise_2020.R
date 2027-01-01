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
p <- subset(inputs, measure == "proportion_at_age" & is.na(sex))
stopifnot(nrow(p) == 286L, all(p$source_type == "digitized"), all(p$age %in% 3:19), all(p$value > 0),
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

# Sex-specific companion estimates are distinct from the older, pooled
# digitizations. Totals from the published columns also guard against
# importing Sub-Antarctic values below the left-hand HAK 4 block.
a <- subset(inputs, !is.na(sex) & measure %in%
  c("numbers_at_age","numbers_at_age_cv","proportion_at_age"))
a$series <- ifelse(a$type == "index", "index", a$fleet)
tab <- subset(a, source_type == "official_table")
chart <- subset(a, source_type == "digitized")
n <- subset(tab, measure == "numbers_at_age")
cv <- subset(tab, measure == "numbers_at_age_cv")
key <- function(z) paste(z$observation_id, z$age, z$sex)
stopifnot(nrow(n) == 616, nrow(cv) == 508, nrow(chart) == 1265,
          all(cv$unit == "ratio"), all(cv$basis == "relative_scale"),
          all(key(cv) %in% key(n)), !anyDuplicated(key(n)), !anyDuplicated(key(cv)),
          !anyDuplicated(key(chart)), all(a$sex %in% c("male","female")),
          all(a$year_basis == "model_year"), all(is.na(a$sampling_time)),
          all(a$season[a$type == "catch"] == "October-April"),
          all(a$season[a$type == "index"] == "January"),
          all(a$value >= 0), all(chart$value > 0),
          all(chart$unit[chart$type == "index"] == "million fish"))
columns <- read.table(text="
series year male female male_cv female_cv
index 2008 102175 190142 13.512 10.222
index 2009 250971 289672 10.143 13.541
West 2009 187068 112001 9.075 11.999
index 2010 167026 201213 13.852 11.065
West 2010 19907 31683 11.996 11.132
index 2011 90097 128712 15.229 12.158
West 2011 73738 81354 18.218 12.667
index 2012 84499 148054 12.511 14.748
index 2013 88246 204787 13.87 14.334
index 2014 100561 220376 16.707 11.711
West 2014 8731 8491 12.809 13.358
East 2015 6161 6627 8.881 10.905
index 2016 181100 273965 13.234 13.393
West 2016 16555 16287 15.692 18.692
index 2018 124830 155394 15.827 17.333
index 2020 64581 118214 35.19 14.11
",header=TRUE,stringsAsFactors=FALSE)
for (j in seq_len(nrow(columns))) {
  ref <- columns[j, ]
  z <- subset(tab, series == ref$series & year == ref$year)
  for (s in c("male","female")) {
    stopifnot(sum(z$value[z$sex == s & z$measure == "numbers_at_age"]) == ref[[s]],
      abs(sum(z$value[z$sex == s & z$measure == "numbers_at_age_cv"]) -
        ref[[paste0(s,"_cv")]]) < 1e-8)
  }
}
stopifnot(max(n$age[n$fleet %in% "West" & n$year == 2009]) == 17,
          max(n$age[n$fleet %in% "West" & n$year == 2010]) == 18,
          !any(n$series == "index" & n$year == 2013 & n$age %in% 21:22),
          !any(n$year == 2020 & n$age %in% c(12,19,20,21,22)))
cell <- function(d, x, yr, sx, ag, expected) {
  v <- d$value[d$series == x & d$year == yr & d$sex == sx & d$age == ag]
  stopifnot(length(v) == 1L, abs(v - expected) < 1e-8)
}
cell(n, "West", 2009, "male", 3, 1878)
cell(n, "East", 2015, "female", 2, 5)
cell(cv, "West", 2016, "female", 24, 2.132)
cell(n, "index", 2018, "female", 26, 518)
cell(n, "index", 2020, "male", 23, 0)
cell(cv, "index", 2020, "male", 23, 14.81)
cell(chart, "West", 1992, "female", 6, .093)
cell(chart, "West", 2008, "female", 6, .137)
cell(chart, "East", 1998, "male", 8, .073)
cell(chart, "East", 2007, "male", 9, .101)
cell(chart, "index", 1992, "male", 12, .053)
cell(chart, "index", 2000, "female", 8, .035)
cell(chart, "index", 2007, "female", 5, .075)

# Cross-check with observed stems in Figures B1, B3 and B6. Compare
# relative shape only within the displayed 3-19+ range. This calculation
# does not alter inputs, assign missing ages or recover exact likelihoods.
values <- rbind(n,chart)
panel <- function(d) paste0(ifelse(d$type == "index","B1",
                       ifelse(d$fleet == "East","B3","B6")),"_",d$year)
stopifnot(setequal(panel(values), unique(p$observation_id)),
          !length(intersect(panel(n), panel(chart))))
residual <- vapply(seq_len(nrow(p)), function(j) {
  z <- values[panel(values) == p$observation_id[j] & values$age >= 3, ]
  at <- pmin(z$age,19L) == p$age[j]
  if (!any(at)) return(NA_real_)
  sum(z$value[at]) / sum(z$value) - p$value[j]
}, numeric(1))
stopifnot(all(p$observation_id[is.na(residual)] == "B3_2015"),
          all(p$age[is.na(residual)] == 19L),
          sum(is.finite(residual)) == 285,
          max(abs(residual[p$observation_id %in% panel(n)]),na.rm=TRUE) < .012,
          max(abs(residual), na.rm=TRUE) < .025)

message("Chatham Rise hake source checks passed.")

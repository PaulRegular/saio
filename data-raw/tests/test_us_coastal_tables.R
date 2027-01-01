source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
ids <- c(paste0("fwc_common_snook_", c("atlantic","gulf"), "_2020"),
         paste0("fwc_spotted_seatrout_", c("atlantic","gulf"), "_2024"),
         "ncdmf_southern_flounder_south_atlantic_2019", "asmfc_red_drum_south_2024")
events <- read("assessments", ids, "assessment_id")
inputs <- read("inputs", ids, "assessment_id")
outputs <- read("outputs", ids, "assessment_id")
stopifnot(nrow(events) == 6, all(events$inputs_status == "partial"),
          all(events$outputs_status == "partial"),
          all(events$terminal_year[match(ids, events$assessment_id)] == c(2019,2019,2023,2023,2017,2022)))
check <- function(z, metric, year, value, field = "value") {
  row <- z$measure %in% metric & z$year %in% year
  stopifnot(sum(row) == length(value), isTRUE(all.equal(as.numeric(z[[field]][row]), value)))
}
for (i in 1:2) {
  x <- subset(inputs, assessment_id == ids[i])
  b <- subset(outputs, assessment_id == ids[i] & scenario == "base")
  m <- subset(outputs, assessment_id == ids[i] & scenario == "MCMC_median")
  stopifnot(nrow(x) == c(218,288)[i], nrow(b) == 170, nrow(m) == 102,
            all(is.na(b$lwr)), all(is.na(m$se)), all(m$lwr <= m$value & m$value <= m$upr),
            all(subset(b, measure == "fishing_mortality_at_age")$age == c(7,5)[i]))
  check(x, "landings_numbers", 2019, c(93945,20385)[i])
  check(x, "discard_numbers", 2019, c(48160,133863)[i])
  check(subset(x, survey == "FIM age 1" & age == 1), "relative_abundance_index", 2019, c(.022,.016)[i])
  check(subset(x, survey == "FIM age 2+"), "relative_abundance_index", 2019, c(.353,2.382)[i])
  if (i == 2) {
    check(x, "landings_numbers", 2010, 0)
    check(subset(x, survey == "FIM age 2+"), "relative_abundance_index", 1996, .980)
  }
  check(b, "SSB", 2019, c(2582,2291)[i])
  check(b, "SSB", 2019, c(320,174)[i], "se")
  check(m, "SSB", 2019, c(2065,2069)[i], "lwr")
  check(m, "SSB", 2019, c(3376,2866)[i], "upr")
  check(b, "recruitment", 2019, c(1364,2142)[i])

  x <- subset(inputs, assessment_id == ids[i+2])
  b <- subset(outputs, assessment_id == ids[i+2])
  stopifnot(nrow(x) == c(1731,1681)[i], nrow(b) == 228,
            all(subset(x, measure == "landings_biomass")$unit == "lb"),
            all(as.numeric(subset(x, measure == "frequency_at_length")$length_bin) %% 2 == 0))
  check(subset(x, age == 1), "maturity_at_age", NA, .83)
  check(subset(x, age == 0 & sex == "female"), "natural_mortality_at_age", NA, c(1.065,.924)[i])
  check(subset(x, fleet == "Commercial gillnet"), "landings_biomass", 2023, c(54,856)[i])
  if (i == 2) check(subset(x, source_reference == "Table 5" & length_bin == 26),
                    "frequency_at_length", 1987, 8)
  seine <- subset(x, survey == "FIM 183 m haul seine")
  check(seine, "relative_abundance_index", 2023, c(.412,1.249)[i])
  check(seine, "log_index_sd", 2023, c(.333,.136)[i])
  check(b, "SSB", 2023, c(892,4350)[i])
  check(b, "Fbar", 2023, c(.02,.03)[i], "se")
  check(b, "recruitment", 2023, c(15463,56504)[i])
}
x <- subset(inputs, assessment_id == ids[5])
b <- subset(outputs, assessment_id == ids[5])
stopifnot(nrow(x) == 493, nrow(b) == 116,
          !nrow(subset(x, survey == "FL trawl age 0" & year == 2017)),
          !nrow(subset(x, survey == "GA trawl" & year %in% 1999:2002)))
check(x, "weight_at_age", NA, c(.281,.667,1.206,1.984))
check(x, "maturity_at_age", NA, c(.03,.44,.76,1))
check(x, "natural_mortality_at_age", NA, c(.81,.53,.42,.36))
check(x, "landings_biomass", 2017, 663.9)
check(subset(x, unit == "fish"), "discard_numbers", 2017, 352230)
check(b, "SSB", 2017, 1031)
check(b, "SSB", 2017, 212, "se")
check(b, "recruitment", 2017, 4020)

x <- subset(inputs, assessment_id == ids[6])
b <- subset(outputs, assessment_id == ids[6])
n <- subset(b, measure == "numbers_at_age")
total <- subset(b, measure == "total_numbers")
stopifnot(nrow(x) == 505, nrow(b) == 1135, nrow(n) == 42*21,
          all(table(n$year,n$age) == 1), length(unique(subset(x,type=="index")$survey)) == 7,
          max(abs(tapply(n$value,n$year,sum) - total$value[order(total$year)])) <= 11)
check(subset(x, survey == "SC_Trammel"), "relative_abundance_index", 2022, .877)
check(subset(x, survey == "GA_GillNet"), "log_index_sd", 2022, .207)
check(subset(x, survey == "GA_GillNet"), "recruitment_index", 2022, 10.5/12, "sampling_time")
check(subset(x, fleet == "SC_Recreational"), "discard_numbers", 2022, 1374.21)
check(subset(n, age == 20), "numbers_at_age", 2022, 396)
check(b, "SSB", 2021, 8276)
check(b, "SSB", 2022, 7878)
check(b, "SSB", 2022, 4919, "lwr")
check(b, "SSB", 2022, 10837, "upr")
check(b, "fishing_mortality_at_age", 2022, .424)

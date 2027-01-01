# Cross-check printed assessment endpoints, Table 6 precision and the black CPUE series.
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
ids <- c("mpi_stargazer_sta3_2025", "mpi_stargazer_sta5_2017", "mpi_stargazer_sta7_2026")
a <- read("assessments", ids, "assessment_id")
x <- read("inputs", ids, "assessment_id")
y <- read("outputs", ids, "assessment_id")
a <- a[match(ids, a$assessment_id), ]
stopifnot(all(a$is_current), all(a$is_applied), all(a$terminal_year == c(2024, 2016, 2025)),
          all(a$assessment_year == a$terminal_year + 1), all(is.na(x$age)), all(is.na(y$age)),
          nrow(x) == 258L, nrow(y) == 62L, !any(y$measure %in% c("SSB", "biomass", "fishing_mortality")))
for (i in 1:3) {
  catches <- subset(x, assessment_id == ids[i] & type == "catch")
  stopifnot(all(catches$year == 1987:a$terminal_year[i]), all(catches$unit == "t"),
            all(catches$year_basis == "model_year"),
            tail(catches$value, 1) == c(540, 1264, 781)[i])
}
east <- subset(y, survey == "ECSI winter recruited" & type == "index")
west <- subset(y, survey == "WCSI Kaharoa total" & type == "index")
stopifnot(nrow(east) == 15, nrow(west) == 17,
          all(east$value[match(c(1991, 2009, 2024), east$year)] == c(646, 464, 1034)),
          all(west$value[match(c(1992, 2003, 2013, 2025), west$year)] == c(1450, 834, 2118, 724)),
          all(east$unit == "t"), all(west$unit == "t"),
          round(exp(mean(log(east$value[east$year <= 2016])))) == 577,
          round(exp(mean(log(west$value[west$year %in% 2005:2017]))), 2) == 1762.65,
          all(y$value[y$measure == "survey_biomass_target"] == c(577, 1766)))
cv <- subset(x, measure == "biomass_index_cv")
stopifnot(nrow(cv) == 62L, all(cv$unit == "ratio"), all(cv$basis == "relative_scale"),
          identical(cv$value[cv$year == 2025], 0.23),
          all(cv$value[cv$year == 2024] == c(0.12, 0.24, 0.12)))
cpue <- subset(y, measure == "standardised_cpue_index")
stopifnot(all(cpue$year == 1990:2016), all(cpue$source_type == "digitized"),
          all(cpue$unit == "relative CPUE"), all(cpue$lwr < cpue$value, na.rm = TRUE),
          all(cpue$upr > cpue$value), identical(as.numeric(cpue$year[is.na(cpue$lwr)]), 2013),
          cpue$year[which.max(cpue$value)] == 1993, cpue$value[1] == 1,
          cpue$value[12] == 0.86, tail(cpue$value, 1) == 0.94,
          abs(tail(cpue$value, 1) / mean(cpue$value[1:24]) - 0.94) < 0.015)
message("Verified the three stock-specific stargazer indicators and their historical windows.")

source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
ids <- c("dfo_pacific_cod_5abcd_2020", "dfo_pacific_cod_3cd_2023")
a <- read("assessments", ids, "assessment_id")
x <- read("inputs", ids, "assessment_id")
y <- read("outputs", ids, "assessment_id")
stopifnot(nrow(a) == 2, nrow(x) == 748, nrow(y) == 31, all(is.na(x$age)),
          all(a$terminal_year[match(ids, a$assessment_id)] == c(2020, 2022)),
          all(a$estimate_terminal_year[match(ids, a$assessment_id)] == c(2021, 2023)),
          all(y$lwr <= y$value), all(y$value <= y$upr), !any(y$measure == "SSB"))
for (i in 1:2) {
  catch <- subset(x, assessment_id == ids[i] & fleet == "Combined Canada and USA")
  index <- subset(x, assessment_id == ids[i] & measure == "relative_biomass_index")
  cv <- subset(x, assessment_id == ids[i] & measure == "biomass_index_cv")
  stopifnot(all(catch$year == 1956:c(2020, 2022)[i]), all(catch$unit == "t"),
            all(catch$year_basis == "model_year"), catch$value[1] == c(3729, 1484.6)[i],
            tail(catch$value, 1) == c(425, 135.4)[i], nrow(index) == c(29, 10)[i],
            all(cv$observation_id == index$observation_id), all(cv$unit == "ratio"),
            all(index$unit == "t"), tail(index$value, 1) == c(1004, 500)[i],
            tail(cv$value, 1) == 0.13, all((index$survey == "SYN WCVI") == (i == 2)))
  b <- subset(y, assessment_id == ids[i] & measure == "delay_difference_biomass")
  m <- subset(y, assessment_id == ids[i] & measure == "natural_mortality_average_parameter")
  stopifnot(b$scenario == "Model average", b$unit == "t",
            b$value == c(19634, 10451)[i], b$lwr == c(11318, 4584)[i], b$upr == c(40603, 35428)[i],
            m$scenario == "Reference 1a", m$value == c(0.308, 0.437)[i], is.na(m$year))
}
weights <- subset(x, measure == "mean_body_weight")
stopifnot(nrow(weights) == 12, !2017 %in% weights$year,
          all(weights$assessment_id == ids[2]), all(weights$unit == "kg/fish"),
          weights$value[weights$year == 2019] == 2.375, weights$value[weights$year == 2022] == 1.717,
          !any(x$assessment_id == ids[1] & x$year == 2020 & x$measure == "discard_biomass"))
message("DFO Pacific cod catch, survey, commercial weight and posterior checks passed.")

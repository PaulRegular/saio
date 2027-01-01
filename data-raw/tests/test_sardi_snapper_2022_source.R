source("data-raw/scripts/shared/read_curation_database.R")

for (stock_id in c("sardi_snapper_sgwc", "sardi_snapper_gsv")) {
  sg <- stock_id == "sardi_snapper_sgwc"
  code <- if (sg) "SG/WCS" else "GSVS"
  db <- read_database("database", stock_id = stock_id)
  run <- read_assessment(paste0(stock_id, "_2022"), db)
  a <- run$assessment
  i <- run$inputs
  o <- run$outputs
  h <- run$assumptions
  stopifnot(a$assessment_year == 2022, a$terminal_year == 2022, a$estimate_terminal_year == 2022,
            a$model_family == "SnapEst", a$is_applied, a$is_current,
            all(c(a$inputs_status, a$outputs_status, a$assumptions_status) == "partial"),
            nrow(i) == 12L, nrow(o) == 6L, all(c(i$region, o$region, h$region) == code),
            all(i$year_basis == "model_year"), all(i$season == "October-March"),
            all(is.na(i$age)), !any(i$type == "catch"), !any(o$measure == "SSB"))

  # Table 4-7 and Table 5-1. January 2020 and 2022 are labelled 2019 and 2021.
  b <- i[i$measure == "total_biomass", ]
  se <- i[i$measure == "index_sd", ]
  p <- i[i$measure == "regional_scaling_value", ]
  stopifnot(identical(b$year, c(if (sg) 2013L else 2014L, 2018L, 2019L, 2021L)),
            identical(b$year, se$year), identical(p$year, se$year),
            all(c(b$unit, se$unit) == "t"), all(c(b$sampling_time, se$sampling_time) == .25),
            all(p$basis == "native_covariate"), all(p$unit == "proportion"),
            all(b$value == if (sg) c(280, 192, 177, 108) else c(2780, 343, 811, 404)),
            all(se$value == if (sg) c(152, 63, 34, 65) else c(1444, 130, 125, 124)),
            all(p$value == if (sg) c(.4018, .4421, .5445, .5445) else c(.995, .9412, 1, 1)),
            all(grepl("Oct 2018 - Mar 2019", p$notes[-1])),
            grepl(if (sg) "December 2021" else "January 2022", b$notes[4]),
            any(h$component == "M" & grepl("0.05", h$value, fixed = TRUE)),
            sum(h$setting == "conditioning") == 6L,
            any(h$component == "R" & grepl("2019 and 2020", h$value)))

  # Table E-1 labels harvest as 2021. Biomass and relative egg production refer to 2022.
  bio <- o[o$measure == "fishable_biomass", ]
  harvest <- o[o$measure == "harvest_rate", ]
  egg <- o[o$measure == "egg_production_percent_pristine", ]
  stopifnot(nrow(bio) == 3, all(bio$unit == "t"),
            all(bio$year == c(if (sg) 2005 else 2011, 2020, 2022)),
            all(bio$value == if (sg) c(5244, 469, 543) else c(4300, 343, 368)),
            identical(as.numeric(bio$se), if (sg) c(NA, 53, 65) else c(104, 67, 79)),
            all(harvest$year == c(2019, 2021)),
            all(harvest$value == c(if (sg) .45 else .74, 0)),
            egg$year == 2022, egg$unit == "percent", egg$value == 2)
}

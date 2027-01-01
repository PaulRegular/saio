# Published WGWIDE 2026 matrices cross-checked against ICES Advice SAG.
source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
for (id in c("ices_mac_27_nea_2026", "ices_western_horse_mackerel_ne_atlantic_2026")) {
  mac <- id == "ices_mac_27_nea_2026"
  x <- read("inputs", id, "assessment_id")
  z <- read("outputs", id, "assessment_id")
  a <- read("assessments", id, "assessment_id")
  years <- if (mac) 1998:2025 else 1982:2025
  ages <- if (mac) 2:12 else 0:15
  select <- function(d, type, measure) {
    b <- d[d$type == type & d$measure == measure, ]
    b[order(b$year, b$age), ]
  }
  catch <- select(x, "catch", "numbers_at_age")
  n <- select(z, "population", "numbers_at_age")
  f <- select(z, "mortality", "fishing_mortality_at_age")
  r <- select(z, "recruitment", "recruitment")
  ssb <- select(z, "biomass", "SSB")
  fbar <- select(z, "mortality", "Fbar")
  M <- select(x, "M", "natural_mortality_at_age")
  mat <- select(x, "maturity", "maturity_at_age")
  f_ages <- if (mac) 4:8 else 1:10
  mean_f <- with(f[f$age %in% f_ages, ], tapply(value, year, mean))
  numbers <- n$value[n$age == min(ages)]
  stopifnot(nrow(a) == 1L, a$assessment_year == 2026, a$terminal_year == 2025,
            a$data_url == paste0("https://sag.ices.dk/SAG_API/StockXmlDownload/", if (mac) 25875 else 25892),
            nrow(catch) == length(years) * length(ages), nrow(f) == nrow(catch),
            all(catch$year == rep(years, each = length(ages))), all(catch$age == rep(ages, length(years))),
            all(catch$unit == "thousand fish"), all(n$unit == "thousand fish"), all(f$unit == "yr-1"),
            all(r$age == min(ages)), all(ssb$year == years), all(ssb$unit == "t"),
            all(ssb$lwr < ssb$value), all(ssb$value < ssb$upr),
            all(fbar$age_group == paste(range(f_ages), collapse = "-")),
            max(abs(mean_f - fbar$value)) < if (mac) 0.0005 else 0.000005,
            max(abs(r$value / numbers - 1)) < if (mac) 1e-10 else 0.001,
            all(is.na(M$year)), all(is.na(mat$year)), all(M$age == ages), all(mat$age == ages))
  survey <- function(name) x[x$type == "index" & x$survey %in% name, ]
  if (mac) {
    w <- select(x, "weight", "weight_at_age")
    cw <- select(x, "catch_weight", "weight_at_age")
    ff <- select(x, "biology", "fraction_F_before_spawning")
    fm <- select(x, "biology", "fraction_M_before_spawning")
    total <- select(x, "catch", "catch_biomass")
    biomass <- n$value[n$year <= 2025] * w$value * mat$value * exp(-f$value * ff$value - M$value * fm$value)
    i <- survey("IESSNS")
    j <- survey("rec-IESSNS")
    tags <- survey("tagAsIndex")
    eggs <- survey("Egg-survey")
    stopifnot(nrow(n) == 319, nrow(w) == 308, all(w$unit == "kg/fish"),
              catch$value[catch$year == 2025 & catch$age == 12] == 226039,
              tail(w$value, 1) == 0.465, tail(cw$value, 1) == 0.569, M$value[1] == 0.333,
              mat$value[1] == 0.773, tail(r$value, 1) == 6117286, tail(ssb$value, 1) == 3072051,
              max(abs(tapply(biomass, w$year, sum) / ssb$value - 1)) < 0.002,
              max(abs(tapply(cw$value * catch$value, cw$year, sum) / total$value - 1)) < 0.001,
              nrow(i) == 144, setequal(i$age, 3:11), setequal(i$year, c(2010, 2012:2026)),
              all(i$sampling_time == 0.665), all(i$unit == "native survey index"),
              i$value[i$year == 2010 & i$age == 3] == 1620220,
              all(j$age == 2), setequal(j$year, 2018:2026), all(j$sampling_time == 0.665),
              nrow(tags) == 120, all(tags$sampling_time == 0.5), setequal(tags$year, 2013:2024),
              nrow(eggs) == 10, all(eggs$sampling_time == 0), eggs$value[eggs$year == 2025] == 2014000)
  } else {
    i <- survey("Recruitment")
    stopifnot(nrow(n) == 704, nrow(i) == 46, all(i$age == 0), setequal(i$year, 2003:2025),
              i$value[i$year == 2025 & i$measure == "numbers_at_age"] == 6810787,
              i$value[i$year == 2025 & i$measure == "numbers_at_age_cv"] == 0.22,
              M$value[1] == 1.07, mat$value[3] == 0.3, tail(ssb$value, 1) == 832754,
              tail(r$value, 1) == 22786500, catch$value[1] == 0,
              !2020 %in% survey("Spring acoustics")$year, nrow(survey("Spring acoustics")) == 28,
              setequal(survey("PFA")$year, c(2017:2022, 2025)), nrow(survey("MEGS")) == 24)
  }
}

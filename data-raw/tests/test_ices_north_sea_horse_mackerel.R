source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- paste0("ices_north_sea_horse_mackerel_", 2025:2026)
runs <- read("assessments", id, "assessment_id")
i <- read("inputs", id, "assessment_id")
o <- read("outputs", id, "assessment_id")
recent <- subset(i, assessment_id == id[2])
prior <- subset(i, assessment_id == id[1])
cpue <- subset(recent, survey == "PFA")
joint <- subset(prior, survey == "NS-IBTS + FR-CGFS")

# Current production SAM. Do not fill the absent age tables from the prior run.
stopifnot(nrow(runs) == 2L, runs$assessment_id[as.logical(runs$is_current)] == id[2],
          !any(recent$measure == "numbers_at_age"), !any(recent$type == "catch_weight"),
          nrow(cpue) == 9L, all(cpue$year == 2017:2025), all(abs(cpue$sampling_time - 1/12) < 1e-10),
          all(cpue$value[c(1,8)] == c(494.2,205.9)), is.na(cpue$value[9]),
          all(subset(recent, type == "M" & age %in% c(0,15))$value == c(1.07,.18)),
          subset(recent, type == "maturity" & age == 2)$value == .356599205,
          nrow(joint) == 23L, all(joint$value[c(1,23)] == c(84790.3,9956.5)),
          max(o$year, na.rm = TRUE) == 2025, nrow(o) == 143L, all(o$lwr <= o$value & o$value <= o$upr))
terminal <- subset(o, year == 2025)
stopifnot(terminal$value[terminal$measure == "SSB"] == 63307.0938,
          terminal$value[terminal$measure == "Fbar"] == .0102,
          terminal$value[terminal$measure == "recruitment"] == 397446.1,
          abs(subset(o, assessment_id == id[1] & year == 2024 & measure == "SSB")$value - 74264.05344) < .001)

# 2025 WGWIDE Tables 6.4.1 and 6.4.3. Check the million-fish scale
# independently against annual tonnes of landings and discards.
n <- subset(prior, measure == "numbers_at_age")
w <- subset(prior, type == "catch_weight")
stopifnot(nrow(n) == 23 * 16, all(n$unit == "million fish"), all(w$unit == "kg/fish"),
          sum(is.na(n$value)) == 25, sum(n$value == 0, na.rm = TRUE) == 12,
          subset(n, year == 2002 & age == 1)$value == 71.4,
          subset(n, year == 2004 & age == 3)$value == 102.8,
          is.na(subset(n, year == 2012 & age == 15)$value),
          subset(n, year == 2024 & age == 13)$value == 0,
          subset(w, year == 2024 & age == 15)$value == .33)
x <- merge(n, w, by = c("year","age"))
totals <- subset(prior, measure %in% c("landings_biomass","discard_biomass"))
calc <- with(x, tapply(value.x * value.y * 1000, year, sum, na.rm = TRUE))
reported <- with(totals, tapply(value, year, sum))
stopifnot(nrow(x) == nrow(n), max(abs(calc/reported - 1)) < .021)

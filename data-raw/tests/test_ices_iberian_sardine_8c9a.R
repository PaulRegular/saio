source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "ices_iberian_sardine_8c9a_2026"
i <- read("inputs", id, "assessment_id")
o <- read("outputs", id, "assessment_id")
n <- subset(i, type == "catch" & measure == "numbers_at_age")
index <- subset(i, type == "index")
stopifnot(nrow(n) == 48 * 7, all(n$unit == "thousand fish"), max(n$year) == 2025,
          subset(n, year == 1978 & age == 0)$value == 869437,
          sum(subset(n, year == 2025)$value) == 1255192,
          all(n$sample_size == ifelse(n$year <= 1990, 50, 75)),
          subset(i, year == 2026 & type == "catch")$value == 50582,
          subset(i, year == 1978 & type == "catch_weight" & age == 0)$value == .020,
          subset(i, year == 2026 & type == "weight" & age == 6)$value == .079,
          all(subset(i, type == "M")$value == c(.98,.61,.47,.4,.36,.35,.32)),
          subset(i, type == "maturity" & year == 2026 & age == 2)$value == .99094,
          all(index$year == 2026), nrow(index) == 19L,
          abs(sum(subset(index, survey == "PELAGO")$value) - 7317478) <= 2,
          abs(sum(subset(index, survey == "PELACUS")$value) - 4206053) <= 2,
          subset(index, survey == "IBERAS")$value == 885980,
          subset(index, survey == "DEPM")$value == 386452)

# Distinguish the 1+ SAG stock indicator from SSB in Table 7.4.1.4.
first <- subset(o, measure == "numbers_at_age" & age == 0)
f <- subset(o, measure == "fishing_mortality_at_age" & age %in% 2:5)
fbar <- subset(o, measure == "Fbar" & year <= 2025)
b <- subset(o, measure == "biomass_at_age")
stopifnot(nrow(first) == 49L, all(first$value == subset(o, measure == "recruitment")$value),
          nrow(fbar) == 48L, max(abs(with(f, tapply(value, year, mean)) - fbar$value)) < .0005,
          b$value[b$year == 1978] == 655050, all(b$age_group == "1+"),
          subset(o, measure == "SSB" & year == 1978)$value == 600221,
          all(is.na(subset(o, measure == "SSB")$lwr)),
          all(b$lwr < b$value & b$value < b$upr), all(grepl("95%", b$notes)))

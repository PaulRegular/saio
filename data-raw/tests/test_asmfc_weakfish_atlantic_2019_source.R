source("data-raw/scripts/shared/read_curation_database.R")
db <- read_database("database", stock_id = "asmfc_weakfish_atlantic")
run <- read_assessment("asmfc_weakfish_atlantic_2019", db)
a <- run$assessment
i <- run$inputs
o <- run$outputs
stopifnot(a$assessment_year == 2019, a$framework_year == 2016,
          a$terminal_year == 2017, a$estimate_terminal_year == 2017,
          grepl("M4, S1", a$model_version), a$is_applied, a$is_current,
          all(c(a$inputs_status, a$outputs_status, a$assumptions_status) == "partial"),
          nrow(i) == 751L, nrow(o) == 527L, nrow(run$assumptions) == 36L,
          all(i$year %in% 1982:2017), all(is.na(i$sampling_time)),
          !any(i$type %in% c("M", "maturity", "weight")),
          !any(i$type == "catch" & !is.na(i$age)))

# Check Tables 1, 9 and 10 against published examples, including gaps.
catch <- i[i$type == "catch", ]
land <- catch[catch$measure == "landings_biomass", ]
dead <- catch[catch$measure == "discard_biomass", ]
stopifnot(nrow(land) == 72, nrow(dead) == 72, all(catch$unit == "metric tons"),
          land$value[land$year == 1982 & land$fleet == "Commercial"] == 8835.3,
          land$value[land$year == 1987 & land$fleet == "Recreational"] == 9232.2,
          dead$value[dead$year == 1990 & dead$fleet == "Commercial"] == 592.5,
          dead$value[dead$year == 2017 & dead$fleet == "Recreational"] == 28.6,
          abs(sum(catch$value[catch$year == 2017]) - 385.2) < 1e-6)
young <- i[i$measure == "recruitment_index", ]
adult <- i[i$measure == "relative_abundance_index", ]
age1 <- i[i$measure == "numbers_at_age", ]
cell <- function(x, name, year) {
  v <- x$value[x$survey == name & x$year == year]
  stopifnot(length(v) == 1L)
  v
}
stopifnot(length(unique(young$survey)) == 7L, length(unique(adult$survey)) == 8L,
          identical(young$year[young$survey == "CT LISTS"], c(1984:2009, 2011:2014)),
          cell(young, "RI fall trawl", 1996) == 336.69, cell(young, "NC P195", 2017) == 23.57,
          cell(adult, "NC PSIGNS", 2017) == .33, cell(adult, "DE Bay 30 ft", 1996) == 1147.41,
          cell(adult, "NEFSC fall trawl", 2003) == 170.27,
          cell(adult, "NEAMAP", 2007) == 83.33, cell(adult, "MRIP HPUE", 1982) == .08)

# Figure 23 within each survey's age-1+ series and at the peaks in Figures 6-22.
pair <- merge(adult, age1, by = c("year", "survey", "unit"))
stopifnot(nrow(pair) == 192L, all(pair$value.y <= pair$value.x + .005),
          all(age1$age == 1L), all(age1$basis == "index_scale"),
          all(age1$source_type == "digitized"), all(grepl("Figure 23", age1$source_reference)),
          cell(age1, "NEFSC fall trawl", 1982) == 3.97, cell(age1, "NEFSC fall trawl", 2003) == 139,
          cell(age1, "NEFSC fall trawl", 2008) == 26.3, cell(age1, "NJ Ocean Trawl", 1994) == 126,
          cell(age1, "ChesMMAP", 2004) == 6.8, cell(age1, "ChesMMAP", 2014) == .099,
          cell(age1, "DE Bay 30 ft", 1996) == 216, cell(age1, "SEAMAP", 2017) == 9.32,
          cell(age1, "MRIP HPUE", 2017) == .00261, cell(age1, "NC PSIGNS", 2008) == .274,
          cell(age1, "NEAMAP", 2011) == 233)

# Tables 14-19. Compare published totals within rounding and retain age-6+ zeros.
annual <- function(measure) {
  z <- o[o$measure == measure & is.na(o$fleet), ]
  z <- z[order(z$year), ]
  stopifnot(identical(z$year, 1982:2017))
  z$value
}
N <- o[o$measure == "numbers_at_age", ]
N <- xtabs(value ~ year + age, N)
Fmax <- annual("apical_F")
M <- annual("natural_mortality_at_age")
Z <- annual("total_mortality_summary")
SSB <- annual("SSB")
sel <- o[o$measure == "fleet_selectivity_at_age", ]
ci <- o[o$measure == "natural_mortality_at_age" | (o$measure == "apical_F" & !is.na(o$fleet)), ]
stopifnot(all(dim(N) == c(36,6)), all(N[36, ] == c(7.05, 2.36, .48, .09, .01, 0)),
          all(N[,1] == annual("recruitment")), all(abs(rowSums(N) - annual("total_numbers")) < .031),
          all(abs(Fmax + M - Z) < .011), Fmax[36] == .62, Z[36] == 1.45, M[36] == .83,
          all(SSB[c(1, 5, 16, 36)] == c(15405, 20768, 19197, 1922)),
          all(o$unit[o$measure == "SSB"] == "metric tons"),
          all(o$unit[o$measure == "numbers_at_age"] == "million fish"),
          nrow(ci) == 108L, all(ci$source_type == "official_table"), all(is.na(ci$se)),
          all(startsWith(ci$notes, "Digitized fields: lwr, upr.")),
          all(ci$lwr < ci$value & ci$value < ci$upr),
          ci$upr[ci$year == 1982 & ci$fleet %in% "Commercial"] == 1.46,
          ci$lwr[ci$year == 2017 & ci$measure == "natural_mortality_at_age"] == .61,
          nrow(sel) == 18L, all(sel$source_type == "digitized"),
          all(sel$lwr <= sel$value & sel$value <= sel$upr),
          sel$value[sel$scenario == "1982-1995" & sel$age == 6] == 1,
          sel$value[sel$scenario == "1996-2017" & sel$age == 6] == .61,
          o$value[o$measure == "SSB_threshold"] == 6170)

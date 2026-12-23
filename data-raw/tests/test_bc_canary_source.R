source("data-raw/scripts/shared/read_curation_database.R")
id <- "dfo_canary_bc_2022"
x <- read_assessment(id, read_database(database_dir = "database", assessment_id = id))
i <- x$inputs
o <- x$outputs
stopifnot(x$stocks$scientific_name == "Sebastes pinniger", is.na(x$stocks$charbonneau_id),
  x$stocks$ocean == "Northeast Pacific", x$assessment$is_current, x$assessment$is_applied,
  x$assessment$assessment_year == 2022, x$assessment$terminal_year == 2022,
  x$assessment$estimate_terminal_year == 2023,
  all(x$assessment[c("inputs_status", "outputs_status", "assumptions_status")] == "partial"),
  nrow(i) == 8815L, nrow(o) == 10915L, !any(i$type == "M"))

catch <- i[i$type == "catch" & i$measure == "total_biomass", ]
stopifnot(nrow(catch) == 176L, setequal(catch$year, 1935:2022),
  setequal(catch$fleet, c("TRAWL_FISHERY", "OTHER_FISHERY")), all(catch$unit == "t"))
stopifnot(abs(sum(catch$value[catch$year == 2022]) - 780) < 1e-6,
  catch$value[catch$year == 2022 & catch$fleet == "TRAWL_FISHERY"] == 766.6636648,
  catch$value[catch$year == 2022 & catch$fleet == "OTHER_FISHERY"] == 13.33633516)
indices <- i[i$type == "index" & i$measure %in% c("relative_biomass_index", "total_biomass"), ]
stopifnot(nrow(indices) == 78L, length(unique(indices$survey)) == 7L,
  max(abs(indices$sampling_time - 5/12)) < 1e-12,
  all(indices$unit[indices$survey == "TRAWL_CPUE"] == "relative index"),
  all(indices$unit[indices$survey != "TRAWL_CPUE"] == "t"))
p <- i[i$measure == "proportion_at_age", ]
stopifnot(nrow(p) == 7080L, setequal(p$age, 1:60),
  setequal(p$sex, c("female", "male")), length(unique(p$observation_id)) == 59L,
  all(p$sample_size > 0), all(p$age_error %in% 1:5),
  max(abs(tapply(p$value, p$observation_id, sum) - 1)) < 1e-5,
  !any(p$fleet == "OTHER_FISHERY", na.rm = TRUE),
  !any(p$year > 2017 & p$type == "catch"))

# Preserve both the supplied maturity and the actual source spawning weights.
vector <- function(type, measure, season) {
  v <- i[i$type == type & i$measure == measure & i$sex == "female" &
           !is.na(i$season) & i$season == season & is.na(i$survey), ]
  v <- v[order(v$age), ]
  stopifnot(identical(v$age, as.numeric(0:60)), all(is.na(v$year)))
  v$value
}
begin <- vector("weight", "weight_at_age", "begin_year")
mid <- vector("weight", "weight_at_age", "mid_year")
fec <- vector("biology", "maturity_fecundity_at_age", "spawning")
mat <- i[i$type == "maturity", ]; mat <- mat$value[order(i$age[i$type == "maturity"])]
stopifnot(begin[2] == .003657, mid[2] == .0154462, all(begin > 0),
  all(mat[5:10] > 0), all(fec[1:10] == 0),
  max(abs(fec[11:61]/begin[11:61] - mat[11:61])) < 1e-5,
  all(i$source_type[i$type %in% c("weight", "catch_weight", "biology")] == "reconstructed_source_input"))

ssb <- o[o$measure == "SSB", ]
published <- o[o$measure == "published_terminal_SSB", ]
stopifnot(identical(ssb$year, 1935:2023), all(ssb$sex == "female"), all(ssb$unit == "t"),
  all(is.na(o$se)), all(ssb$lwr > 0 & ssb$lwr <= ssb$value & ssb$value <= ssb$upr),
  all(grepl("95% credible", ssb$notes, fixed = TRUE)),
  ssb$value[ssb$year == 2023] == 10516.1,
  published$value == 10761, published$lwr == 7275, published$upr == 17637,
  !any(o$measure %in% c("numbers_at_age", "fishing_mortality_at_age")))

# The four strongest cohorts are identified in the report text on p. 234.
rec <- o[o$measure == "recruitment", ]
rec <- rec[order(rec$year), ]
stopifnot(identical(rec$year, 1935:2022), all(rec$age == 0),
  all(rec$sex == "combined"), all(rec$region == "BC coast"),
  all(rec$unit == "thousand fish"), all(rec$source_type == "digitized"),
  all(grepl("Figure F.26, upper panel, p. 244", rec$source_reference, fixed = TRUE)),
  all(grepl("90% credible", rec$notes, fixed = TRUE)),
  all(rec$lwr > 0 & rec$lwr < rec$value & rec$value < rec$upr),
  all(rec$year[order(rec$value, decreasing = TRUE)[1:4]] == c(2010, 2003, 2014, 2006)))

# Read the smaller, separately rendered Figure 5 (printed p. 20, PDF page 26)
# for an independent scale and year check of all three quantiles.
source("data-raw/scripts/shared/pacific_figure.R")
pdf <- "source_cache/dfo_canary_bc/supporting_sources/research_2023_070.pdf"
sources <- read.csv("data-raw/provenance/dfo_canary_bc/sources.csv")
sha <- sources$sha256[sources$file == basename(pdf)]
fig5 <- pacific_pdf_raster(pdf, sha, offset = 1361293, bytes = 539243,
                          width = 1740, height = 1262, channels = 3)
# Red-channel threshold excludes grey fill and red projections.
black <- fig5[, , 1] < as.raw(100)
x <- round(291.5 + (rec$year - 1940) * 14.61)
check <- vapply(x, function(col) {
  ink <- which(rowSums(black[62:1122, col + (-1:1)]) > 0) + 61
  gaps <- which(diff(ink) > 1)
  stopifnot(length(gaps) == 2)
  median_line <- mean(ink[(gaps[1] + 1):gaps[2]])
  c(max(ink) - 0.5, median_line, min(ink) + 0.5)
}, numeric(3))
# One Figure 5 pixel spans about 14.85 thousand fish.
pixel <- 5000 / 336.8
stopifnot(max(abs((1093 - check) * pixel - rbind(rec$lwr, rec$value, rec$upr))) < pixel)

m <- o[o$measure == "natural_mortality_at_age", ]
stopifnot(nrow(m) == 10736L, setequal(m$year, 1935:2022),
  all(m$value[m$sex == "female"] == .09329), all(m$value[m$sex == "male"] == .06543),
  all(grepl("90% credible", m$notes, fixed = TRUE)))
cat("Canary source values, fleet/sex coverage, timing, effective maturity and uncertainty checks passed.\n")

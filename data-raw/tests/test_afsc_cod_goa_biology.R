# Cross-check the GOA biological outputs against the run control, separate
# SS3 report sections, reported female SSB and the three observed catches.
source("data-raw/scripts/shared/read_curation_database.R")
id <- "afsc_cod_goa_2026"
stock <- read_database("database", assessment_id = id)
out <- stock$outputs
cache <- file.path("source_cache", "afsc_cod_goa", id)
run <- file.path(cache, "model24_0_native_report_reconstruction")
ctl <- readLines(file.path(cache, "accepted_model", "Model24_0.ctl"))
sso <- readLines(file.path(run, "Report.sso"), warn = FALSE)
section <- function(label, pattern) {
  i <- which(startsWith(sso, label))
  stopifnot(length(i) == 1L)
  j <- min(which(seq_along(sso) > i & !nzchar(trimws(sso))))
  read.table(text = grep(pattern, sso[i:j], value = TRUE))
}

growth <- out[match(c("length_at_age_1_5_parameter", "asymptotic_length", "growth_rate",
                      "growth_sd_young", "growth_sd_old"), out$measure), ]
stopifnot(
  grepl("^1[.]5 +#_Age", ctl[41]), grepl("^999 +#_Growth_Age", ctl[42]),
  grepl("^1 +#_First_Mature_Age", ctl[49]),
  grepl("age 1.5.*asymptotic", stock$assumptions$value[stock$assumptions$setting == "growth_model"]),
  all(is.na(growth$age)), all(growth$type == "parameter"),
  all(growth$value == c(17.64, 99.46, 0.19, 4.01, 9.1)),
  all(growth$se == c(0.303, 0.015, 0.002, 0.182, 0.347)),
  !any(out$measure %in% c("growth_length_at_age", "growth_sd_length_at_age"))
)

yrs <- 1977:2025
w <- subset(out, type == "biology" & unit == "kg per fish")
stopifnot(
  nrow(w) == 49L * 11L * 10L, all(w$source_type == "native_model"),
  all(w$sex == "combined"), all(w$age_group[w$age == 10] == "10+"),
  all(is.na(w$se) & is.na(w$lwr) & is.na(w$upr)),
  setequal(w$year, yrs), setequal(w$age, 0:10),
  !anyDuplicated(w[c("year", "age", "measure", "fleet", "survey")])
)
grid <- function(x) {
  stopifnot(nrow(x) == 49L * 11L)
  matrix(x$value[order(x$year, x$age)], nrow = 49L, byrow = TRUE)
}
jan <- grid(subset(w, measure == "weight_at_age"))
spawn <- grid(subset(w, measure == "maturity_fecundity_at_age"))
mid <- grid(subset(w, measure == "midyear_weight_at_age"))
bio <- section("Biology_at_age_in_endyr report:47", "^1 ")
jan_report <- section("MEAN_BODY_WT(Begin) report:48", "^1 ")
stopifnot(
  identical(bio$V7, 0:10), all(bio$V16 == jan[49, ]),
  all(bio$V17 == mid[49, ]), all(bio$V20 == spawn[49, ]),
  all(jan == as.matrix(jan_report[match(yrs, jan_report$V2), 4:14])),
  all(spawn[, 1] == 0), all(spawn <= jan), all(jan > 0)
)

# Thousand fish times kg per fish gives tonnes.
n <- grid(subset(out, measure == "numbers_at_age"))
annual <- function(x) x$value[match(yrs, x$year)]
stopifnot(
  max(abs(rowSums(n * jan) - annual(subset(out, measure == "total_biomass")))) < 1,
  max(abs(rowSums(n * spawn) / 2 - annual(subset(out, measure == "SSB")))) < 1
)
dead <- section("CATCH_AT_AGE report:40", " dead .* TIME ")
fleets <- c("Trawl fishery", "Longline and jig fishery", "Pot fishery")
for (k in seq_along(fleets)) {
  x <- subset(dead, V2 == k)
  cw <- grid(subset(w, fleet == fleets[k]))
  catch <- subset(stock$inputs, type == "catch" & measure == "total_biomass" & fleet == fleets[k])
  stopifnot(identical(x$V8, yrs), all(cw[49, ] == bio[[22 + k * 3]]),
            max(abs(rowSums(as.matrix(x[12:22]) * cw) - annual(catch))) < 0.06)
}
surveys <- c("NMFS bottom-trawl survey", "NMFS longline survey", "ADFG", "Seine")
for (k in seq_along(surveys)) {
  sw <- grid(subset(w, survey == surveys[k]))
  stopifnot(all(sw[49, ] == bio[[22 + (k + 3) * 3]]))
}
cat("Verified Model 24.0 growth parameters, weights, historical biomass and fleet catches.\n")

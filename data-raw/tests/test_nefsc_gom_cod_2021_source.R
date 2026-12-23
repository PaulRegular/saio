source("data-raw/scripts/shared/read_curation_database.R")
x <- read_assessment("nefsc_gom_cod_2021_m02")
i <- x$inputs
o <- x$outputs
key <- function(z) paste(z$year, z$age)
grid <- expand.grid(year = 1982:2019, age = 1:9)

stopifnot(
  x$assessment$stock_id == "ck_nefsc_saw_morhua_gom",
  !x$assessment$is_current,
  x$assessment$is_applied,
  x$assessment$terminal_year == 2019,
  x$assessment$inputs_status == "partial",
  x$assessment$outputs_status == "partial",
  nrow(i) == 1728L,
  sum(i$type == "catch") == 38L * 9L,
  sum(i$type == "index" & i$survey == "NEFSC spring") == 38L * 9L,
  sum(i$type == "index" & i$survey == "NEFSC fall") == 38L * 9L,
  sum(i$type == "catch_weight") == 38L * 9L,
  sum(i$type == "weight") == 38L * 9L,
  all(vapply(split(i[i$type %in% c("catch", "index", "catch_weight", "weight"), ],
    interaction(i$type[i$type %in% c("catch", "index", "catch_weight", "weight")],
      i$survey[i$type %in% c("catch", "index", "catch_weight", "weight")], drop = TRUE)),
    function(z) nrow(z) == 38L * 9L, logical(1))),
  setequal(key(i[i$type == "catch", ]), key(grid)),
  setequal(key(i[i$type == "index" & i$survey == "NEFSC spring", ]), key(grid)),
  setequal(key(i[i$type == "index" & i$survey == "NEFSC fall", ]), key(grid)),
  all(i$unit[i$type == "catch"] == "fish"),
  all(i$unit[i$type == "index"] == "thousand fish"),
  all(i$unit[i$type %in% c("weight", "catch_weight")] == "kg"),
  all(i$value[i$type == "M"] == 0.2),
  all(is.na(i$year[i$type %in% c("M", "maturity")])),
  all(i$source_type[i$type == "maturity"] == "reconstructed_source_input"),
  all(grepl("digitized", i$notes[i$type == "maturity"], ignore.case = TRUE)),
  nrow(o) == 342L,
  sum(o$source_type == "digitized") == 310L,
  all(grepl("M02MODEL_SUPPLEMENT.pdf, Figure", o$source_reference[o$source_type == "digitized"])),
  setequal(unique(o$year), 1982:2019),
  all(o$source_type[o$year >= 2012 & o$measure %in% c("SSB", "recruitment",
      "fishing_mortality_at_age")] == "official_table"),
  all(is.na(o$se)),
  o$value[o$measure == "SSB" & o$year == 2019] == 3083,
  o$value[o$measure == "recruitment" & o$year == 2019] == 1298,
  o$value[o$measure == "fishing_mortality_at_age" & o$year == 2019] == 0.16,
  grepl("historical", x$stocks$common_name, ignore.case = TRUE),
  grepl("pre-2023", x$stocks$area, fixed = TRUE),
  grepl("not assigned to any successor stock", x$stocks$notes, fixed = TRUE)
)

# Check the new estimates against independent readings of the current
# series, including the 1988 recruitment peak and 2019 decline.
series <- function(measure) {
  rows <- o[o$measure == measure, ]
  stopifnot(setequal(rows$year, 1982:2019), nrow(rows) == 38L)
  rows$value[match(1982:2019, rows$year)]
}
n <- subset(o, measure == "numbers_at_age")
stopifnot(all(n$age_group[is.na(n$age)] == "4+"), sum(is.na(n$age)) == 38L)
n$age[is.na(n$age)] <- 4L
stopifnot(all(table(n$year, n$age) == 1L))
naa <- xtabs(value ~ year + age, n)
rec <- series("recruitment")
totals <- series("total_numbers")
b <- series("total_biomass")
ssb <- series("SSB")
f <- series("fishing_mortality_at_age")
stopifnot(
  all(naa[,1] == rec),
  max(abs(rowSums(naa) - totals)) <= 86,
  max(abs(totals[c(1,7,19,38)] - c(36600,54900,18300,5400))) < 100,
  which.max(rec) == 7L, abs(max(rec) - 30200) < 60,
  max(abs(ssb[c(1,9,19)] - c(25200,22700,10400))) < 100,
  max(abs(f[c(1,7,19)] - c(.68,.66,.63))) < .01,
  max(abs(b[c(1,9,38)] - c(41600,36600,4500))) < 120, all(ssb < b)
)

# The unidentified ages within 4+ still bound the biomass for each year.
weight <- xtabs(value ~ year + age, subset(i, type == "weight"))
young <- rowSums(naa[, 1:3] * weight[, 1:3])
stopifnot(all(b >= young + naa[,4] * apply(weight[,4:9], 1, min)),
          all(b <= young + naa[,4] * apply(weight[,4:9], 1, max)))

cat("NEFSC 2021 Gulf of Maine cod source coverage, units, provenance, legacy boundary, and reported outputs passed.\n")



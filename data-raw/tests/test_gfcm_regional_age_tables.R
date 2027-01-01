# Source-specific checks for the 2020–21 forms.
get_form <- function(stock, year = 2020) {
  e <- new.env()
  sys.source(file.path("data-raw/scripts", stock, paste0("import_", year, ".R")), envir = e)
  stopifnot(e$added$assessments$assessment_year == year, e$added$assessments$terminal_year == year - 1)
  e$added
}

x <- get_form("gfcm_red_mullet_adriatic")
in_age <- subset(x$inputs, measure == "numbers_at_age")
catches <- subset(in_age, type == "catch")
n <- subset(x$outputs, measure == "numbers_at_age")
f <- subset(x$outputs, measure == "fishing_mortality_at_age")
ssb <- subset(x$outputs, measure == "SSB")
mw <- subset(x$inputs, type == "catch_weight")
m <- subset(x$inputs, type == "M")
stopifnot(nrow(catches) == 70, all(catches$unit == "thousand fish"),
          tail(catches$value, 1) == 1365.608,
          nrow(subset(in_age, type == "index")) == 56,
          !any(in_age$type == "index" & in_age$age == 0),
          identical(as.numeric(subset(n, age == 0)$value - subset(x$outputs, measure == "recruitment")$value),
                    as.numeric(2006:2019 == 2009)),
          tail(ssb$value, 1) == 7587,
          all(abs(rowMeans(matrix(f$value, ncol = 5, byrow = TRUE)[, 2:4]) -
                  subset(x$outputs, measure == "Fbar")$value) < .011))
# Mid-year biomass is approximate because weight and F are rounded in the form.
ss <- n$value * exp(-.5 * (f$value + m$value)) * mw$value * (n$age > 0)
stopifnot(max(abs(tapply(ss, n$year, sum) / ssb$value - 1)) < .03)

x <- get_form("gfcm_horse_mackerel_black_sea", 2021)
idx <- subset(x$inputs, type == "index")
stopifnot(nrow(idx) == 16 * 7, all(idx$value[idx$age == 0] == idx$value[idx$age == 6]),
          nrow(subset(x$inputs, type == "catch_weight")) == 106,
          nrow(subset(x$outputs, source_type == "digitized")) == 61,
          subset(x$outputs, year == 2020 & measure == "SSB")$value == 16848)
# Reproduce the report's 2005 pre-correction sum of products factor.
y <- subset(x$inputs, year == 2005)
ratio <- sum(y$value[y$type == "catch_weight"] * y$value[y$measure == "numbers_at_age" &
                                                       y$type == "catch"]) /
         y$value[y$measure == "landings_biomass"]
stopifnot(abs(ratio - 1.17549) < .0001)

stocks <- c("gfcm_hake_eastern_ionian", "gfcm_red_mullet_eastern_ionian", "gfcm_red_mullet_aegean")
for (i in 1:3) {
  x <- get_form(stocks[i])
  catch <- subset(x$inputs, measure == "numbers_at_age")
  stopifnot(nrow(catch) == 17 * c(6, 5, 5)[i], sum(is.na(catch$value)) == c(36, 30, 0)[i],
            tail(subset(x$inputs, type == "M")$value, 1) == c(.24, .29, .50)[i],
            all(grepl("unresolved", catch$unit)),
            !any(x$inputs$type == "index"),
            subset(x$outputs, measure == "SSB" & year == 2019)$value == c(2643, 899, 12379)[i],
            subset(x$outputs, measure == "Fbar" & year == 2019)$value == c(.367, .33, .15)[i])
}

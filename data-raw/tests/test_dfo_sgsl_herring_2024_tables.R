source("data-raw/scripts/shared/read_curation_database.R")
id <- "dfo_herring_4tvn_spring_2024"
db <- read_database("database", assessment_id = id, tables = c("inputs", "outputs"))
out <- db$outputs

# Table 5 has a dash for age 10. The last printed weight belongs to 11+.
w <- subset(db$inputs, type == "catch_weight" & fleet == "Fixed gear" &
              season == "spring" & year == 2022)
stopifnot(setequal(w$age, c(3:9, 11)), all(w$unit == "kg per fish"),
          w$value[w$age == 9] == 0.237, w$value[w$age == 11] == 0.178)

# Check each numerical cell independently of the importer's HTML table parser.
path <- "source_cache/dfo_herring_4tvn_spring/dfo_sgsl_herring_spring_2023"
html <- readLines(file.path(path, "2025_4t_spring_rebuilding_plan.html"), encoding = "UTF-8", warn = FALSE)
cells <- function(fig, n) {
  first <- grep(paste0(">Figure ", fig, " table</caption>"), html, fixed = TRUE)
  end <- min(which(grepl("</table>", html, fixed = TRUE) & seq_along(html) > first))
  values <- grep("<td>", html[first:end], fixed = TRUE, value = TRUE)
  stopifnot(length(first) == 1L, length(values) == 46 * n)
  matrix(as.numeric(gsub("<[^>]+>", "", values)), ncol = n, byrow = TRUE)
}
check <- function(z, reference, unit) {
  z <- z[order(z$year), ]
  stopifnot(identical(z$year, 1978:2023), all(z$year == reference[, 1]),
    all(z$unit == unit), all(is.na(z$age)), all(is.na(z$se)),
    all(grepl("95%", z$notes)), all(z$lwr < z$value & z$value < z$upr))
  values <- cbind(z$value, z$lwr, z$upr)
  if (unit == "tonnes") {
    stopifnot(all(z$season == "April 1"), all(z$age_group == "4+"),
      all(z$source_type == ifelse(z$year >= 2022, "official_document", "official_table")),
      all(values[45:46, ] == rbind(c(33214, 22412, 57440), c(28245, 18477, 49755))),
      all(round(values / 1000) == reference[, -1]),
      all(values[1:44, ] == reference[1:44, -1] * 1000))
  } else {
    stopifnot(all(z$source_type == "official_table"), all(values == reference[, -1]))
  }
}
s <- subset(out, measure == "SSB")
stopifnot(nrow(s) == 92L, sum(s$source_type == "derived_source_output") == 46L)
check(subset(s, season == "April 1"), cells(4, 4), "tonnes")
m <- subset(out, measure == "natural_mortality_at_age")
tab <- cells(5, 7)
check(subset(m, age_group == "2-6"), tab[, 1:4], "per year")
check(subset(m, age_group == "7-11+"), tab[, c(1, 5:7)], "per year")
cat("April SSB and both M groups verified for all 46 years.\n")

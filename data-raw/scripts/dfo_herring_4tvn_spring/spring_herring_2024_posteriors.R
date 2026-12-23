# DFO's text versions give numerical tables for the two published figures.
spring_herring_2024_posteriors <- function(source_dir) {
  files <- c("2025_4t_spring_rebuilding_plan.html", "2024_029_advice.pdf")
  manifest <- read.csv("data-raw/provenance/dfo_sgsl_herring_spring_2023/sources.csv")
  sources <- manifest[match(files, manifest$file), ]
  paths <- file.path(source_dir, files)
  hashes <- vapply(paths, function(path) {
    con <- file(path, "rb")
    on.exit(close(con))
    as.character(openssl::sha256(con))
  }, character(1))
  stopifnot(all(hashes == tolower(sources$sha256)))
  plan <- xml2::read_html(readBin(paths[1], "raw", file.size(paths[1])))
  table_for <- function(figure) {
    node <- xml2::xml_find_all(plan, sprintf("//table[caption='Figure %d table']", figure))
    stopifnot(length(node) == 1L)
    tab <- as.matrix(rvest::html_table(node[[1]]))
    stopifnot(all(is.finite(tab)), identical(as.integer(tab[, 1]), 1978:2023))
    tab
  }
  ssb <- table_for(4)
  m <- table_for(5)
  stopifnot(ncol(ssb) == 4L, colnames(ssb)[2] == "SSB in t", ncol(m) == 7L,
    endsWith(colnames(m)[2], "ages 2 to 6"), endsWith(colnames(m)[5], "ages 7 to 11+"))

  # Figure 28 of 2024/058 shows kt. Confirm the scale of all three columns
  # against the higher precision estimates in the advice before converting.
  page <- pdftools::pdf_text(paths[2])[6]
  exact <- rbind(c(33214, 22412, 57440), c(28245, 18477, 49755))
  stopifnot(grepl("SSB (age 4+)", page, fixed = TRUE), grepl("April 1", page),
    all(vapply(format(exact, big.mark = ",", trim = TRUE), grepl,
               logical(1), x = page, fixed = TRUE)),
    all(round(exact / 1000) == tail(ssb[, 2:4], 2)))
  estimates <- ssb[, 2:4] * 1000
  recent <- ssb[, 1] >= 2022
  estimates[recent, ] <- exact

  rows <- function(values, group, biomass = FALSE) {
    stopifnot(all(0 < values[, 2] & values[, 2] < values[, 1] & values[, 1] < values[, 3]))
    data.frame(
      assessment_id = "dfo_herring_4tvn_spring_2024",
      type = if (biomass) "biomass" else "mortality",
      measure = if (biomass) "SSB" else "natural_mortality_at_age",
      fleet = "", survey = "", sex = "", region = "",
      season = if (biomass) "April 1" else "", year = 1978:2023,
      age = NA_integer_, age_group = group, value = values[, 1], se = NA_real_,
      lwr = values[, 2], upr = values[, 3], unit = if (biomass) "tonnes" else "per year",
      source_type = if (biomass) ifelse(recent, "official_document", "official_table") else "official_table",
      source_reference = if (biomass) ifelse(recent,
        paste(sources$url[2], "DFO SAR 2024/029 p. 6, Biomass"),
        paste(sources$url[1], "Figure 4 table. DFO 2024/058 Figure 28, p. 109.")) else
        paste(sources$url[1], "Figure 5 table. DFO 2024/058 Figure 32, p. 112."),
      notes = if (biomass) paste(
        "April 1 spawning biomass at ages 4+. MCMC median and 95% limits.",
        ifelse(recent, "Reported in tonnes in the advice.",
          "Rounded kt multiplied by 1000. Figure 4 labels the column t, but Figure 28 and the advice confirm kt.")
      ) else paste("Annual instantaneous M for the age group. MCMC median and 95% limits.",
        "The source reports a shared rate for all ages in this group."),
      scenario = ""
    )
  }
  rbind(rows(estimates, "4+", TRUE), rows(m[, 2:4], "2-6"), rows(m[, 5:7], "7-11+"))
}

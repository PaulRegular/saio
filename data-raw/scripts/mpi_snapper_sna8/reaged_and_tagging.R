# Supplement to 577_import_mpi_snapper_sna8_2024.R. Run after the three
# source checksums, headers and make_inputs/make_assumption are available.
assessment_pages <- pdftools::pdf_text(source_files[1L])

# FAR 2024/49 Appendix 4 reports individual ages through 65. These are the
# re-aged, landings-weighted distributions, before the model's 30+ grouping.
# Table A4 counts otoliths and landings for the whole sample. Tables 3 and
# 4 identify model year and season. None give per-age sample counts.
samples <- read.table(text = "
gear fishing_year year season otoliths landings tonnes
BT 1974/75 1975 Spring 434 6 52.1
BT 1975/76 1976 Spring 220 3 14.0
BPT 1974/75 1975 Spring 389 4 166.1
BPT 1975/76 1976 Spring 515 5 226.8
BPT 1977/78 1978 Summer 419 4 32.7
BPT 1978/79 1979 Spring-summer 1197 13 172.3
", header = TRUE, stringsAsFactors = FALSE)
read_reaged <- function(page, tab, gear) {
  meta <- samples[samples$gear == gear, , drop = FALSE]
  lines <- strsplit(assessment_pages[[page]], "\n")[[1L]]
  stopifnot(any(startsWith(lines, paste0("Table ", tab, ": Proportions at age"))))
  header <- grep("^Age +", lines, value = TRUE)
  stopifnot(length(header) == 1L,
            identical(strsplit(trimws(header), " +")[[1L]],
              c("Age", as.vector(rbind(meta$fishing_year, meta$gear)))))
  lines <- grep("^[0-9]+ +[01][.]", lines, value = TRUE)
  stopifnot(identical(as.integer(sub(" .*", "", lines)), 1:65))

  # Four decimals identify the start of each proportion. A blank CV
  # remains missing even for a positive proportion (BPT 1976 age 31).
  cells <- lapply(lines, function(x) {
    tokens <- strsplit(trimws(x), " +")[[1L]][-1L]
    p <- grep("^[01][.][0-9]{4}$", tokens)
    cv <- grep("^[0-9]+[.][0-9]{3}$", tokens)
    stopifnot(length(p) == nrow(meta), length(p) + length(cv) == length(tokens),
              all((cv - 1L) %in% p))
    ratio <- rep(NA_real_, length(p))
    ratio[match(cv - 1L, p)] <- as.numeric(tokens[cv])
    c(as.numeric(tokens[p]), ratio)
  })
  values <- do.call(rbind, cells)
  do.call(rbind, lapply(seq_len(nrow(meta)), function(i) {
    m <- meta[i, ]
    fleet <- if (gear == "BT") "Single trawl (BT)" else "Pair trawl (BPT)"
    source <- paste0("FAR 2024/49, Appendix 4, Table ", tab,
                     " (PDF p. ", page, "), ", m$fishing_year, " ", gear,
                     ". Tables ", if (gear == "BT") "3" else "4", " and A4.")
    note <- paste0("Re-aged fishery sample weighted by estimated numbers landed. ",
                   "Source ages 1-65 before the model's 30+ grouping. ",
                   "Table A4 reports ", m$otoliths, " otoliths in ", m$landings,
                   " landings (", sprintf("%.1f", m$tonnes), " t). ",
                   "No per-age sample count.",
                   if (gear == "BT" && m$year == 1976)
                     " Table 3 lists four landings for this year." else "")
    d <- data.frame(fleet, region = "SNA 8", season = m$season, year = m$year,
                    year_basis = "model_year", age = 1:65, value = values[, i],
                    observation_id = paste("SNA8", gear, m$year, sep = "_"))
    p <- make_inputs(d, "catch", "proportion_at_age", "proportion",
                     "proportion", source, note)
    d$value <- values[, nrow(meta) + i]
    cv <- make_inputs(d[!is.na(d$value), ], "catch", "relative_standard_error",
                      "relative_scale", "ratio", source,
                      "CV of the re-aged proportion. Blank CVs omitted. No per-age sample count.")
    rbind(p, cv)
  }))
}
historical_ages <- rbind(read_reaged(84, "A6", "BT"), read_reaged(85, "A7", "BPT"))
stopifnot(nrow(historical_ages) == 637L)

# Section 3.6 gives the actual biomass observations. Table 7 identifies
# 1990, resolving the reference to 1994 in the selectivity discussion.
tag_lines <- unlist(strsplit(assessment_pages, "\n"))
stopifnot(any(grepl("1990, 9505 t (CV 0.18) and 2002, 10 442 t (CV 0.12)",
                    tag_lines, fixed = TRUE)),
          any(grepl("^Tag biomass +1990, 2002 +2 +Lognormal +0.18, 0.12", tag_lines)))
tag_data <- data.frame(survey = "SNA 8 tagging programme",
                       year = c(1990, 2002), year_basis = "model_year",
                       value = c(9505, 10442),
                       observation_id = c("SNA8_tag_1990", "SNA8_tag_2002"))
tag_biomass <- make_inputs(tag_data, "index", "total_biomass", "biomass",
                           "tonnes", "FAR 2024/49, section 3.6, p. 36.",
                           "Absolute biomass of fish aged 3 years and older. Table 7 confirms the model years.")
tag_biomass$source_type <- "official_document"
tag_data$value <- c(.18, .12)
tag_cv <- make_inputs(tag_data, "index", "biomass_index_cv", "relative_scale",
                      "ratio", "FAR 2024/49, Table 7 and section 3.6.",
                      "Observation CV for the age 3+ tagging biomass estimate.")
tag_model <- make_assumption("index", "tag_biomass_likelihood",
  "Lognormal, knife-edge selection from age 3, fixed catchability 1.0",
  "FAR 2024/49, section 4.2 and Table 7.",
  "Table 7 and section 3.6 agree on 1990 and 2002 despite one reference to 1994.")
tag_model$survey <- tag_data$survey[1L]

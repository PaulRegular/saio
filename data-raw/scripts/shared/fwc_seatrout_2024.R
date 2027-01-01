# Match printed frequencies to the nearest year and total-length row.
seatrout_lengths <- function(p) {
  mid <- p$x + p$width / 2
  header <- p$y[grepl("^(19|20)[0-9]{2}$",p$text) & p$y < 200]
  y <- max(header)
  years <- which(p$y == y & grepl("^(19|20)[0-9]{2}$",p$text))
  stopifnot(length(years)>25)
  cells <- which(p$y > y + 3 & p$y < 535 & grepl("^[0-9]+$", p$text))
  bins <- cells[mid[cells] < min(mid[years])-10]
  bin <- as.numeric(p$text[bins])
  stopifnot(identical(bin, seq(2, max(bin), 2)))
  body <- setdiff(cells,bins)
  dx <- abs(outer(mid[body], mid[years], "-"))
  dy <- abs(outer(p$y[body], p$y[bins], "-"))
  j <- max.col(-dx,ties.method="first")
  i <- max.col(-dy,ties.method="first")
  stopifnot(!anyDuplicated(cbind(i,j)), max(apply(dx,1,min)) < min(diff(mid[years]))/2, max(apply(dy,1,min)) < 4)
  data.frame(year = as.numeric(p$text[years][j]), bin = bin[i], value = as.numeric(p$text[body]))
}

import_seatrout <- function(coast) {
  a <- as.integer(coast == "Atlantic")
  x <- coastal_tables(paste0("fwc_spotted_seatrout_", tolower(coast)), "Stock Synthesis",
                      2023, "shared/fwc_spotted_seatrout_2024", version = "3.30.22.1", region = paste("Florida", coast))
  tab <- x$table
  input <- x$input
  out <- x$output
  setting <- x$setting
  years <- 1986:2023
  com <- tab(81, years, 5)
  mrip <- tab(86 + a, years, 7)
  released <- tab(88 + a, years, 5)
  cpue <- tab(90:91 + 2*a, years, 10)
  stopifnot(all(abs(mrip[,2] + released[,3] - released[,4]) <= 1))
  inputs <- rbind(
    input("catch", "landings_biomass", "biomass", com[,2+2*a], "lb", "Table 4", years,
          fleet = "Commercial gillnet", notes = "Includes other minor gears."),
    input("catch", "landings_biomass", "biomass", com[,3+2*a], "lb", "Table 4", years,
          fleet = "Commercial hook and line"),
    input("catch", "landings_numbers", "numbers", mrip[,2], "fish", "Table 7", years, fleet = "Recreational"),
    input("catch", "discard_numbers", "numbers", released[,3], "fish", "Table 8", years,
          fleet = "Recreational", notes = "Dead releases at 8% mortality."),
    input("index", "relative_abundance_index", "index_scale", cpue[,2], "standardized fish per trip",
          "Table 9", years, survey = "MRIP"),
    input("index", "abundance_index_cv", "relative_scale", cpue[,3], "ratio", "Table 9", years, survey = "MRIP")
  )
  for (p in c(94,97)) {
    # Atlantic columns start later. Earlier rows contain only the Gulf values.
    q <- tab(p, 2001:2023, 11)[,c(1,5+5*a,6+5*a)]
    if (!a) q <- rbind(tab(p, (if (p == 94) 1997 else 1998):2000, 6)[,c(1,5,6)], q)
    name <- if (p == 94) "FIM 183 m haul seine" else "FIM 21.3 m bag seine"
    ref <- if (p == 94) "Table 10" else "Table 12"
    inputs <- rbind(inputs,
      input("index", if (p == 94) "relative_abundance_index" else "recruitment_index",
            "index_scale", q[,2], "relative to mean", ref, q[,1], survey = name),
      input("index", "log_index_sd", "log_scale", q[,3], "log scale", ref,
            q[,1], survey = name, notes = "Standard error reported on log scale."))
  }

  words <- x$words()
  for (p in c(82,84,95)) {
    length_data <- seatrout_lengths(words[[p+a]])
    ref <- c("Table 5", "Table 6", "Table 11")[match(p, c(82,84,95))]
    inputs <- rbind(inputs, input(if (p == 95) "index" else "catch", "frequency_at_length",
      "native_frequency", length_data$value, "fish", ref, length_data$year,
      fleet = if (p == 82) "Commercial gillnet" else if (p == 84) "Commercial hook and line" else NA,
      survey = if (p == 95) "FIM 183 m haul seine" else NA,
      obs = paste(ref, length_data$year, sep = "_"), bin = length_data$bin,
      notes = "Observed total-length samples in cm. Blank bins omitted. Likelihood sample sizes unresolved."))
  }
  inputs <- rbind(inputs, input("maturity", "maturity_at_age", "proportion",
    c(0,.83,rep(1,7)), "proportion", "Section 2.1.5, PDF p. 16", age = 0:8, sex = "female",
    origin = "official_document", notes = "Both coasts. Model age 8 is 8+."))
  # The schedule in Table 3 extends past the population plus group.
  m <- strsplit(trimws(strsplit(x$pages[79], "\n")[[1]]), "[[:space:]]+")
  m <- do.call(rbind, lapply(m[lengths(m) == 9 & grepl("^[0-9]+$", vapply(m, function(z) z[1], ""))], as.numeric))
  stopifnot(all(m[,1] == 0:12), nrow(m) == 13)
  for (j in 0:1) inputs <- rbind(inputs,
    input("M", "natural_mortality_at_age", "per_year", m[,3+4*a+2*j], "per year",
          "Table 3", age = 0:12, sex = c("female","male")[j+1],
          notes = "Reported Lorenzen schedule, including ages beyond 8+. SS used internal scaling over ages 2-12."))
  b <- tab(110:111 + 2*a, years, 8)
  f <- tab(109, years, 5)
  outputs <- rbind(
    out("mortality", "Fbar", f[,2+2*a], "per year", "Table 15", years,
        group = "2-4", se = f[,3+2*a], notes = "All fleets. Reported SD, natural scale, base model."),
    out("biomass", "total_biomass", b[,2], "tonnes", "Table 16", years),
    out("biomass", "SSB", b[,4], "tonnes", "Table 16", years, sex = "female"),
    out("population", "total_numbers", b[,6], "thousand fish", "Table 16", years),
    out("recruitment", "recruitment", b[,7], "thousand fish", "Table 16", years, 0),
    out("biomass", "SSB_ratio_to_B0", b[,8], "ratio", "Table 16", years,
        sex = "female", notes = "SSB/SSB0."))
  assumptions <- rbind(
    setting("population", "structure", "Two sexes. Spawning and age-0 recruitment January 1. Ages 0-8+.", "pp. 30-31"),
    setting("biology", "spawning_biomass", "User-defined maturity at age. Female weight proportional to fecundity.", "Section 3.1.2.3.3"),
    setting("M", "schedule", "Lorenzen by sex with target 0.45 per year over ages 2-12.", "Section 3.1.2.3.2 and Table 3"),
    setting("recruitment", "dynamic", "Beverton-Holt. Steepness, log R0 and sigma R estimated. Lognormal deviations for 1978-83 and 1984-2023.", "Section 3.1.2.5"),
    setting("catch", "structure", "Commercial gillnet, commercial hook and line, recreational. Commercial hybrid F, recreational F parameters. Recreational release mortality 8%.", "pp. 33, 35 and 43"),
    setting("index", "design", "Bag seine recruitment index. Haul seine post-YOY and recreational CPUE indices with length selectivity.", "Sections 3.1.2.6-7"),
    setting("index", "timing", "unknown", "Sections 3.1.2.6-7", "Exact model offsets unresolved."),
    setting("population", "likelihood", "Lognormal catch and indices. Multinomial length and conditional age data. BIOAGES excluded.", "pp. 36-37"))
  rows <- trimws(strsplit(x$pages[108], "\n")[[1]])
  w <- sub(".* ", "", grep("[0-9]\\.[0-9]+$", rows, value = TRUE))
  stopifnot(length(w) == 18)
  for (k in 1:9) assumptions <- rbind(assumptions,
    setting("population", if (k <= 5) "length_weight_francis" else "conditional_age_weight_francis",
            w[k+9*a], "Table 14", fleet = c("Commercial gillnet","Commercial hook and line","Recreational",NA,NA)[(k-1)%%5+1],
            survey = c(NA,NA,NA,"FIM 183 m haul seine","MRIP")[(k-1)%%5+1]))
  x$assemble(assumptions, inputs, outputs,
    "Partial Stock Synthesis import. Preserve sex-specific M and coastal trajectories. Annual conditional age matrices and exact index settings remain unresolved.")
}

# Stock Synthesis base runs for three BC groundfish assessments.
source("data-raw/scripts/shared/read_curation_database.R")
source("data-raw/scripts/shared/audit_values.R")
ids <- c("dfo_canary_bc_2022", "dfo_pop_bc_2023", "dfo_yellowtail_bc_2024")
folders <- file.path("source_cache", c("dfo_canary_bc", "dfo_pop_bc", "dfo_yellowtail_bc"),
                     c("supporting_sources", ids[2:3]))
codes <- c("24.01", "21.01", "02.01")

check_bc <- function(k, i, o) {
  folder <- folders[k]
  lines <- readLines(file.path(folder, "native", paste0("data.", codes[k], ".ss")), warn = FALSE)
  fleets <- read.table(text = lines[32:c(39, 40, 38)[k]])[[6]]
  # Annual rows only. Fleet codes below zero indicate excluded indices.
  get_block <- function(header) {
    first <- grep(header, lines)
    last <- min(which(startsWith(lines, "-9999") & seq_along(lines) > first))
    stopifnot(length(first) == 1L)
    tab <- read.table(text = lines[(first + 1L):(last - 1L)])
    tab[tab[, 1] >= 1935, ]
  }
  catch <- get_block("^#_Year Season Fleet Catch")
  survey <- get_block("^#_Year Month Fleet Observation")
  survey <- survey[survey[, 3] > 0, ]
  names_index <- fleets[survey[, 3]]
  if (k == 1) names_index[survey[, 3] == 1] <- "TRAWL_CPUE"
  check <- function(x, tab, label, col = 4) {
    name <- ifelse(x$type == "index", x$survey, x$fleet)
    key <- paste(x$year, name)
    pos <- match(paste(tab[, 1], label), key)
    stopifnot(nrow(x) == nrow(tab), !anyDuplicated(key), !anyNA(pos),
              all(abs(x$value[pos] - tab[, col]) < 1e-7))
    if (all(x$type == "index") && col == 4)
      stopifnot(all(abs(x$sampling_time[pos] - (tab[, 2] - 1) / 12) < 1e-8))
  }
  check(subset(i, type == "catch" & measure == "total_biomass"), catch, fleets[catch[, 3]])
  check(subset(i, type == "index" & measure %in% c("relative_biomass_index", "total_biomass")),
        survey, names_index)
  check(subset(i, measure == "log_index_sd"), survey, names_index, 5)

  # Each composition contains one joint female/male age distribution.
  comp <- get_block("^#_year month fleet sex part ageerr")
  p <- subset(i, measure == "proportion_at_age")
  n <- c(60, 60, 45)[k]
  name <- ifelse(p$type == "catch", p$fleet, p$survey)
  row <- match(paste(p$year, name), paste(comp[, 1], fleets[abs(comp[, 3])]))
  col <- p$age + ifelse(p$sex == "male", n, 0)
  stopifnot(nrow(p) == nrow(comp) * 2 * n, all(comp[, 4] == 3), !anyNA(row),
            !anyDuplicated(data.frame(row, col)), all(p$age %in% seq_len(n)),
            all(p$sex %in% c("female", "male")), all(p$sample_size == comp[row, 9]),
            all(abs(p$value - as.matrix(comp)[cbind(row, 9 + col)]) < 1e-10))
  # Reconstructed schedules are constant. Check the first year by sex and fleet.
  path <- file.path(folder, if (k == 3) "native_reference" else "fixed_biology_evaluation",
                    "wtatage.ss_new")
  weights <- as.matrix(read.table(text = grep("^1935 +", readLines(path), value = TRUE)))
  w <- subset(i, measure %in% c("weight_at_age", "maturity_fecundity_at_age"))
  fleet_id <- match(ifelse(w$type == "catch_weight", w$fleet, w$survey), fleets)
  implicit <- ifelse(w$season == "begin_year", 0, ifelse(w$season == "spawning", -2, -1))
  fleet_id[is.na(fleet_id)] <- implicit[is.na(fleet_id)]
  key <- paste(match(w$sex, c("female", "male")), fleet_id)
  pos <- match(key, paste(weights[, 3], weights[, 6]))
  stopifnot(!anyNA(pos), !anyDuplicated(data.frame(key, w$age)),
            all(abs(w$value - weights[cbind(pos, w$age + 7L)]) < 1e-8))

  # Sex-specific posterior mortality or base point estimate.
  if (k == 3) {
    report <- readLines(file.path(folder, "native_reference", "Report.sso"), warn = FALSE)
    for (section in c("NUMBERS_AT_AGE", "F_AT_AGE")) {
      first <- grep(paste0("^", section, " report:"), report)
      end <- min(which(seq_along(report) > first & !nzchar(trimws(report))))
      values <- read.table(text = report[(first + 1):(end - 1)], header = TRUE,
                           check.names = FALSE)
      quantity <- "fishing_mortality_at_age"
      if (section == "NUMBERS_AT_AGE") {
        values <- values[values[["Beg/Mid"]] == "B", ]
        quantity <- "numbers_at_age"
      }
      for (s in 1:2) {
        states <- subset(values, Sex == s & Era == "TIME" & Yr %in% 1935:2024)
        x <- as.matrix(states[as.character(0:45)])
        rownames(x) <- states$Yr
        records <- subset(o, sex == c("female", "male")[s] & measure == quantity)
        stopifnot(nrow(x) == 90, !nrow(audit_age_matrix(records, x)))
      }
    }
  }
  m <- subset(o, measure == "natural_mortality_at_age")
  expected <- list(c(.09329, .06543), c(.05229, .05939), c(.12568, .102273))[[k]]
  stopifnot(all(m$value == expected[match(m$sex, c("female", "male"))]),
            all(m$unit == "per year"))
  if (k == 2) {
    ssb <- subset(o, measure == "SSB")
    coast <- subset(ssb, region == "BC coast" & year == 2024)
    stopifnot(identical(c(coast$lwr, coast$value, coast$upr), c(44390, 61965, 90825)))
    for (area in c("3CD", "5DE", "5ABC")) {
      path <- file.path(folder, "reporting", paste0("subarea", area, ".csv"))
      x <- read.csv(path, row.names = 1)
      z <- subset(ssb, region == area)
      stopifnot(all(abs(c(z$lwr, z$value, z$upr) - x[c("5%", "50%", "95%"), "Bcurr"]) < 1e-6))
    }
  } else {
    path <- list.files(file.path(folder, "posterior"), pattern = "rds$", full.names = TRUE)
    draws <- readRDS(path)
    alpha <- if (k == 1) .025 else .05
    metric <- if (k == 1) "SSB" else "spawning_biomass_posterior"
    z <- subset(o, measure == metric)
    for (j in seq_len(nrow(z))) {
      y <- draws$b[draws$year == z$year[j]]
      limits <- quantile(y, c(alpha, .5, 1 - alpha))
      stopifnot(length(y) == (if (k == 1) 500 else 1944),
                all(abs(limits - c(z$lwr[j], z$value[j], z$upr[j])) < 1e-6))
    }
  }
  cat(ids[k], nrow(p), "age proportions matched, along with catches, surveys, M and SSB.\n")
}

read_bc <- function(tab) .saio_local_tables("database")$read(tab, ids, "assessment_id")
inputs <- read_bc("inputs")
outputs <- read_bc("outputs")
for (k in seq_along(ids)) {
  check_bc(k, subset(inputs, assessment_id == ids[k]), subset(outputs, assessment_id == ids[k]))
}

# Run with Rscript from the SAIO root. Requires pdftools and the cached
# assessments. Compare values by year and age independently of the importers.
source("data-raw/scripts/shared/read_curation_database.R")
ids <- c("dfo_cod_4t4vn_2019", "dfo_herring_4tvn_spring_2024",
  "dfo_american_plaice_4t_2016", "dfo_haddock_4x5y_2016",
  "nafo_cod_3m_2026", "dfo_herring_sog_2025")
reports <- c("dfo_cod_4t4vn/dfo_cod_4t4vn_2024/40805542.pdf",
  "dfo_herring_4tvn_spring/dfo_sgsl_herring_spring_2023/2024_058_support.pdf",
  "ck_dfo_platessoides_4t/dfo_american_plaice_4t_2016/assessment_2016_057.pdf",
  "ck_dfo_aeglefinus_4x5y/dfo_haddock_4x5y_2016/assessment_2017_006.pdf",
  "nafo_cod_3m/nafo_cod_3m_2026/nafo_scr26_023_cod3m_2026.pdf",
  "dfo_herring_sog/dfo_herring_sog_2025/DFO_SOG_herring_2025_stock_update.pdf")
pdf <- function(j) suppressMessages(pdftools::pdf_text(file.path("source_cache", reports[j])))
rows <- function(p) trimws(unlist(strsplit(p, "\n", fixed = TRUE)))

read_cases <- function() {
  read <- .saio_local_tables("database")$read
  tables <- c("inputs", "assumptions", "outputs")
  db <- lapply(setNames(tables, tables), read, ids = ids, id_column = "assessment_id")
  lapply(ids, function(id) lapply(db, function(z) subset(z, assessment_id == id)))
}

# Select columns after the year. Ignore inequalities only outside the selected
# ages. An unrecognised token within a selected age must fail the check.
annual <- function(pages, years, cols) {
  z <- grep("^(19|20)[0-9]{2}[*]? +[-0-9n<]", rows(pages), value = TRUE)
  fields <- strsplit(gsub("< +", "<", gsub("[,*]", "", z)), " +")
  fields <- fields[as.integer(substr(z, 1, 4)) %in% years]
  stopifnot(identical(vapply(fields, "[", character(1), 1), as.character(years)))
  cells <- do.call(rbind, lapply(fields, "[", cols + 1L))
  cells[cells %in% c("-", "na")] <- NA
  ref <- matrix(as.numeric(cells), nrow = length(years), dimnames = list(years, NULL))
  stopifnot(sum(is.na(ref)) == sum(is.na(cells)))
  ref
}

check <- function(x, metric, unit, ref, ages = NA, field = "value", keep_na = FALSE,
                  rounding = 0) {
  z <- x[x$measure == metric, ]
  ref <- as.matrix(ref)
  stopifnot(!is.null(rownames(ref)), ncol(ref) == length(ages))
  key <- paste(z$year, z$age)
  cells <- paste(rep(rownames(ref), length(ages)), rep(ages, each = nrow(ref)))
  take <- keep_na | !is.na(ref)
  at <- match(cells[take], key)
  label <- paste(z$assessment_id[1], metric, field)
  if (anyNA(at) || anyDuplicated(key) || length(at) != nrow(z) ||
      !nrow(z) || !all(z$unit %in% unit)) stop(label, " keys or units")
  bad <- which(xor(is.na(z[[field]][at]), is.na(ref[take])) |
    abs(z[[field]][at] - ref[take]) > rounding + 1e-10 * pmax(1, abs(ref[take])))
  if (length(bad)) stop(label, " at year/age ", key[at[bad[1]]],
    " database ", z[[field]][at[bad[1]]], " source ", ref[take][bad[1]],
    " mismatches ", length(bad))
}

audit_canadian <- function(db) {
  for (i in seq_along(ids)) {
    x <- db[[i]]$inputs
    y <- db[[i]]$outputs
    a <- db[[i]]$assumptions
    p <- pdf(i)
    assumed <- function(k, v) any(a$setting == k & grepl(v, a$value, fixed = TRUE))
    thousand <- "thousand fish"
    if (i == 1) {
      # DFO 2019/038. Table 5 starts at age 0 and Table 7 at age 1.
      yr <- 1971:2018
      stopifnot(assumed("age_range", "2-12+"), assumed("recruitment_age", "2"),
        any(grepl("RV and MS catches (ages 2-11)", p, fixed = TRUE)))
      check(x, "landings_numbers_at_age", thousand, annual(p[34:35], yr, 1:10), 3:12)
      check(subset(x, type == "catch"), "total_biomass", "t", annual(p[30:31], 1965:2018, 5))
      mat <- annual(p[44], c(1950, 1963, 1964, 1968, 1974, 1977, 1985, 1988, 1994, 1997, 1998), 1:11)
      mat <- mat[findInterval(1950:2018, as.numeric(rownames(mat))), ]
      rownames(mat) <- 1950:2018
      check(x, "maturity_at_age", "proportion mature", mat, 2:12)
      trawl <- function(id, n, w) {
        r <- subset(x, survey == id)
        check(r, "weight_at_age", "kg per fish", w, 2:11)
        check(r, "proportion_at_age", "proportion", n / rowSums(n), 2:11)
        check(r, "total_biomass", "kg per tow", rowSums(n * w))
        stopifnot(all(r$source_type[r$type == "index"] == "reconstructed_source_input"))
      }
      trawl("DFO September RV survey", annual(p[38:39], yr, 3:12), annual(p[42:43], yr, 2:11))
      trawl("Mobile Sentinel August survey", annual(p[47], 2003:2018, 3:12),
        annual(p[48], 2003:2018, 3:12))
      long <- subset(x, survey == "Longline Sentinel survey")
      n <- annual(p[52], 1995:2017, 5:11)
      check(long, "proportion_at_age", "proportion", n / rowSums(n), 5:11)
      ls <- annual(p[51], 1995:2006, 1:3)
      check(long, "total_biomass", "kg per 1,000 hooks",
        setNames(exp(c(ls[, 1], ls[1:11, 3])), 1995:2017))
      check(y, "biomass_at_age", "t", annual(p[54:55], yr, 1:11), 2:12)
      check(y, "SSB", "t", annual(p[54:55], yr, 14))
      check(y, "fishing_mortality_at_age", "yr-1", annual(p[56:57], yr, 1:11), 2:12)
      check(y, "numbers_at_age", thousand, annual(p[58:59], yr, 1:11), 2:12)
      check(y, "recruitment", thousand, annual(p[58:59], yr, 1), 2)
      for (group in c("3+", "5+")) {
        col <- if (group == "3+") 12 else 13
        check(subset(y, age_group == group), "total_numbers", thousand, annual(p[58:59], yr, col))
        check(subset(y, age_group == group), "total_biomass", "t", annual(p[54:55], yr, col))
      }
      check(subset(y, age_group == "9+"), "Fbar", "yr-1", annual(p[56:57], yr, 13))
      stopifnot(grepl("0.72 for the RV", p[17], fixed = TRUE),
        grepl("0.46 for the MS", p[17], fixed = TRUE),
        grepl("0.81 (55% annually)", p[18], fixed = TRUE),
        grepl("0.85 (57% annually)", p[18], fixed = TRUE))
      check(subset(y, survey == "DFO September RV survey"), "q", "1", c("NA" = 0.72))
      check(subset(y, survey == "Mobile Sentinel August survey"), "q", "1", c("NA" = 0.46))
      check(subset(y, age_group == "5-8"), "natural_mortality_at_age", "per_year", c("2018" = 0.81))
      check(subset(y, age_group == "9+"), "natural_mortality_at_age", "per_year", c("2018" = 0.85))
      check(subset(y, age_group %in% c("5-8", "5\u20138")), "Fbar", "yr-1", annual(p[56:57], yr, 12))
    }
    if (i == 2) {
      # Spring spawners only. The winter mortality and timing of spawning
      # are not applied to the January 1 age-4+ biomass.
      yr <- 1978:2023
      stopifnot(assumed("ages", "2-11+"), assumed("maturity", "ages 2-3 immature"))
      z <- rows(p[30:74])
      tab <- function(no, years, cols) {
        start <- which(startsWith(z, paste0("Table ", no, ".")))
        end <- which(seq_along(z) > start & startsWith(z, "Table "))[1]
        if (no == 15) end <- which(seq_along(z) > start & z == "Fall spawners")[1]
        annual(z[start:(end - 1)], years, cols)
      }
      # Table 1 shows zero mobile landings in both seasons for the 2023 SS row.
      landings <- gsub(" +", " ", rows(p[26]))
      dir <- file.path("source_cache", dirname(reports[2]))
      scale <- pdftools::pdf_text(file.path(dir, "2016_060_acoustic_scale.pdf"))[45]
      methods <- pdftools::pdf_text(file.path(dir, "2022_068_assessment_methods.pdf"))[22]
      stopifnot(startsWith(landings[grep("^2023 FS", landings) - 1], "SS 6 0 82 0 "),
        grepl("catch-at-age (thousands)", scale, fixed = TRUE),
        grepl("100% maturation occurring between the ages of 3 and 4", methods, fixed = TRUE))
      mat <- c(0, 0, rep(1, 8))
      check(x, "maturity_at_age", "proportion", matrix(mat, 1, dimnames = list("NA", NULL)), 2:11)
      fixed <- subset(x, fleet == "Fixed gear")
      mobile <- subset(x, fleet == "Mobile gear")
      check(fixed, "numbers_at_age", thousand, tab(4, yr, 1:10), 2:11)
      check(fixed, "weight_at_age", "kg per fish", tab(5, yr, 1:10), 2:11)
      check(mobile, "numbers_at_age", thousand, rbind(tab(8, 1978:2022, 1:10),
        "2023" = rep(0, 10)), 2:11)
      check(mobile, "weight_at_age", "kg per fish", tab(9, 1978:2022, 1:10), 2:11)
      check(subset(x, survey == "Spring fixed-gear CPUE"), "numbers_at_age",
        "number per net-haul", tab(13, 1990:2021, 1:8), 4:11)
      check(subset(x, survey == "4Tmno acoustic survey"), "numbers_at_age",
        thousand, tab(15, 1994:2023, 1:9), 2:10)
      check(y, "biomass_at_age", "tonnes", tab(18, yr, 1:10), 2:11)
      check(y, "numbers_at_age", thousand, tab(19, yr, 1:10), 2:11)
      check(y, "fishing_mortality_at_age", "per_year", tab(20, yr, 1:10), 2:11)
      check(y, "Fbar", "per_year", tab(20, yr, 11))
      check(subset(y, source_type == "derived_source_output"), "SSB", "tonnes", rowSums(tab(18, yr, 3:10)))
      check(y, "recruitment", thousand, tab(19, yr, 1), 2)
      check(y, "mature_biomass_at_age", "tonnes", sweep(tab(18, yr, 1:10), 2, mat, "*"), 2:11)
      check(subset(y, source_type == "derived_source_output"), "total_biomass",
        "tonnes", rowSums(tab(18, yr, 1:10)))
      check(subset(y, source_type == "derived_source_output"), "total_numbers",
        thousand, rowSums(tab(19, yr, 1:10)))
      check(subset(y, age_group == "4+"), "total_numbers", thousand, tab(19, yr, 11))
      check(subset(y, age_group == "4+"), "total_biomass", "tonnes", tab(18, yr, 11))
    }
    if (i == 3) {
      # Tables 2-7. No RV observations in 2003. The reported age-16+
      # weight of zero that year remains distinct from a missing weight.
      yr <- 1976:2015
      stopifnot(assumed("model_ages", "4-16+"), assumed("M_age_groups", "4-9 and 10+"),
        any(grepl("standard deviation set at 0.075", p, fixed = TRUE)))
      check(subset(x, type == "catch"), "numbers_at_age", thousand, annual(p[22], yr, 1:13), 4:16, rounding = 0.5)
      check(subset(x, survey == "DFO Research Vessel Trawl Survey"), "numbers_at_age",
        thousand, annual(p[23], yr, 1:13), 4:16, rounding = 0.05)
      check(subset(x, survey == "Mobile Gear Sentinel Survey"), "numbers_at_age",
        thousand, annual(p[24], 2003:2015, 1:13), 4:16, rounding = 0.05)
      check(x, "weight_at_age", "kg/fish", annual(p[25], yr, 1:13), 4:16, rounding = 0.0005)
      check(x, "maturity_at_age", "proportion", annual(p[26], yr, 1:13), 4:16, rounding = 0.0005)
      n <- annual(p[27], yr, 1:13)
      check(y, "numbers_at_age", thousand, n, 4:16)
      check(y, "total_numbers", thousand, rowSums(n))
      # The VPA recruitment table differs from age-4 N in Table 7.
      rec <- subset(y, measure == "recruitment")
      stopifnot(all(rec$age == 4), all(rec$unit == thousand),
                all(rec$value[match(yr, rec$year)] != n[, 1]),
                rec$value[rec$year == 2015] == 397000)
      stopifnot(any(grepl("55,023 t", p, fixed = TRUE)))
      check(subset(y, year == 2015), "SSB", "t", c("2015" = 55023))
    }
    if (i == 4) {
      # DFO 2017/006. Table 8 has two ambiguous cells. The framework
      # confirms 2014 age 1 only. The 2015 age 2 value remains absent.
      yr <- 1970:2015
      catch <- subset(x, fleet == "Commercial fishery")
      check(catch, "numbers_at_age", thousand, annual(p[18:19], yr, 1:16), 1:16)
      check(catch, "weight_at_age", "kg/fish", annual(p[20:21], yr, 1:16), 1:16)
      survey <- subset(x, survey == "DFO Summer RV")
      index <- annual(p[23:24], yr, 1:13)
      framework <- file.path("source_cache", dirname(reports[4]), "framework_vpa_2017_026.pdf")
      fw <- pdftools::pdf_text(framework)
      stopifnot(grepl("168,470", fw[31], fixed = TRUE),
        index["2014", 1] == 168470, grepl("12,4322", p[24], fixed = TRUE))
      index["2015", 2] <- NA
      check(survey, "numbers_at_age", thousand, index, 1:13)
      check(survey, "weight_at_age", "kg/fish", annual(p[25:26], yr, 1:15), 0:14)
      stopifnot(assumed("age_structure", "Ages 1-11+"), assumed("natural_mortality", "ages 10-11+"),
        grepl("M fixed at 0.2, except 0.3, 0.6, and 0.9", p[30], fixed = TRUE))
      m <- matrix(0.2, 31, 11, dimnames = list(1985:2015, NULL))
      m[16:31, 10:11] <- rep(c(0.3, 0.6, 0.9), c(5, 5, 6))
      check(x, "natural_mortality_at_age", "per year", m, 1:11)
      check(y, "fishing_mortality_at_age", "per year", annual(p[29], 1985:2015, 1:11), 1:11)
      check(y, "Fbar", "per year", annual(p[29], 1985:2015, 12))
      check(y, "numbers_at_age", thousand, annual(p[30:31], 1985:2016, 1:11), 1:11)
      check(y, "SSB", "t", annual(p[30:31], 1985:2016, 12))
      n <- annual(p[30:31], 1985:2016, 1:11)
      check(y, "total_numbers", thousand, rowSums(n))
      check(y, "recruitment", thousand, n[, 1], unique(y$age[y$measure == "recruitment"]))
      # Time-invariant framework per-recruit biology and production diagnostics.
      fw15 <- rows(fw[40])
      bio <- read.table(text = fw15[grep("^Age +M +PR", fw15) + 1:11])
      stopifnot(identical(bio[[1]], 1:11))
      check(subset(x, is.na(year)), "weight_at_age", "kg/fish",
        matrix(bio[[5]], 1, dimnames = list("NA", NULL)), 1:11)
      check(x, "maturity_at_age", "proportion",
        matrix(bio[[6]], 1, dimnames = list("NA", NULL)), 1:11)
      t11 <- rows(p[28])
      for (k in c("N", "q")) {
        raw <- t11[grep(paste0("^Age +", k, " +Estimate"), t11) + 1:10]
        diag <- read.table(text = gsub(",", "", raw))
        for (field in c("value", "se")) {
          v <- diag[[if (field == "se") 3 else 2]]
          if (k == "q") check(y, "q", "relative catchability",
            matrix(v, 1, dimnames = list("NA", NULL)), diag[[1]], field)
          if (k == "N") check(y, "terminal_parameter_numbers_at_age", thousand,
            matrix(v, 1, dimnames = list("2016", NULL)), diag[[1]], field)
        }
      }
    }
    if (i == 5) {
      # SCR 26/023. Age-1 catch is set to zero in the production run.
      # Catch zeros at older ages and grouped survey zeros are missing.
      yr <- 1988:2025
      stopifnot(assumed("modeled_ages", "1-8+"), assumed("M_prior_cv", "0.15"),
        assumed("survey_timing_alpha", "0.50"), assumed("survey_timing_beta", "0.58"),
        any(grepl("catch at age 1 data was set equal to zero", p, fixed = TRUE)))
      check(x, "total_biomass", "tonnes", annual(p[11], yr, 1))
      catch <- annual(p[12:13], setdiff(yr, 2002:2005), 1:8)
      catch[catch == 0] <- NA
      catch[, 1] <- 0
      check(subset(x, type == "catch"), "numbers_at_age", thousand, catch, 1:8, keep_na = TRUE)
      # Table 4 prints blank cells at 2005 age 7 and 2018 age 15.
      survey <- annual(p[15], yr, 1:19)
      for (year in c("2005", "2018")) {
        age <- if (year == "2005") 7 else 15
        survey[year, ] <- append(survey[year, 1:18], NA_real_, after = age - 1)
      }
      check(subset(x, type == "index"), "numbers_at_age", thousand, survey, 1:19, keep_na = TRUE)
      grouped <- cbind(survey[, 1:7], rowSums(survey[, 8:19]))
      grouped[grouped == 0] <- NA
      check(x, "index_by_age_group", thousand, grouped, 1:8, keep_na = TRUE)
      check(x, "catch_weight_at_age", "kg/fish", annual(p[14], yr, 1:8), 1:8)
      check(x, "weight_at_age", "kg/fish", annual(p[16], yr, 1:8), 1:8)
      check(x, "maturity_at_age", "proportion", annual(p[17], yr, 1:8), 1:8)
      check(y, "age_at_maturity_50_percent", "years", annual(p[17], yr, 9))
      for (name in c("Prior", "Posterior")) {
        z <- grep(paste0("^", name, " "), rows(p[21]), value = TRUE)
        values <- as.numeric(strsplit(z, " +")[[1]][-1])
        check(if (name == "Prior") x else y, "natural_mortality_at_age", "year^-1",
          matrix(values, 1, dimnames = list("NA", NULL)), 1:8)
      }
      check(y, "fishing_mortality_at_age", "year^-1", annual(p[19], yr, 1:8), 1:8)
      check(y, "numbers_at_age", thousand, annual(p[20], yr, 1:8), 1:8)
      check(y, "total_numbers", thousand, annual(p[20], yr, 9))
      check(y, "mature_numbers", thousand, annual(p[20], yr, 10))
      metrics <- c("total_biomass", "SSB", "recruitment", "Fbar")
      units <- c("tonnes", "tonnes", thousand, "year^-1")
      for (j in 1:4) for (k in 1:3) {
        ref <- annual(p[18], yr, 3 * (j - 1) + k)
        age <- unique(y$age[y$measure == metrics[j]])
        stopifnot(length(age) == 1L, is.na(age) || (j == 3L && age == 1L))
        check(y, metrics[j], units[j], ref, age,
          c("value", "lwr", "upr")[k])
      }
    }
    if (i == 6) {
      # Table 1 identifies the models by h and Mb, not by filename suffix.
      dir <- file.path("source_cache", dirname(reports[6]), "native")
      fits <- lapply(list.files(dir, "^fit_parBatSOG_.*[.]rds$", full.names = TRUE), readRDS)
      labels <- vapply(fits, function(f)
        sprintf("%.2f %.3f", f$repOpt$rSteepness_p, f$ctlList$hypo$ddBaseM), character(1))
      fits <- fits[match(c("0.70 0.562", "0.65 0.562", "0.75 0.562", "0.70 0.532", "0.70 0.584"), labels)]
      d <- fits[[1]]$data
      stopifnot(assumed("dimensions", "Ages 1-10+"), assumed("official_model", "five SISCAH"),
        all(vapply(fits, function(f) f$fYear == 1951 && f$lYear == 2023 &&
          isTRUE(all.equal(f$data, d)), logical(1))),
        d$densityDepM == 1, all(d$ageCompWeight_g[4:5] == 0), all(d$A_apgt[, , 4:5, ] == -1),
        any(grepl("highest weighting of 0.34", p, fixed = TRUE)),
        any(grepl("weight of 0.165", p, fixed = TRUE)))
      yr <- 1951:2023
      at_age <- function(z) matrix(z, nrow = length(yr), byrow = TRUE, dimnames = list(yr, NULL))
      check(subset(x, type == "index"), "total_biomass", "thousand t",
        setNames(as.numeric(d$combI_pt), yr))
      for (g in 1:3) {
        r <- subset(x, fleet == fits[[1]]$gearLabs[g])
        stopifnot(all(r$sampling_time[r$type == "catch"] == d$fleetTiming_g[g]))
        check(r, "total_biomass", "thousand t", setNames(d$C_pgt[1, g, ], yr))
        counts <- at_age(d$A_apgt[, 1, g, ])
        counts[counts == -1] <- NA
        check(r, "composition_sample_count", "fish", counts, 1:10)
        check(r, "weight_at_age", "kg/fish", at_age(d$W_apgt[, 1, g, ]), 1:10)
      }
      check(subset(x, type == "weight"), "weight_at_age", "kg/fish", at_age(d$W_apt), 1:10)
      check(x, "maturity_at_age", "proportion",
        matrix(fits[[1]]$ctlList$hypo$matVec, 1, dimnames = list("NA", NULL)), 1:10)
      for (j in 1:5) {
        check(y, paste0("OM", j, "_mpd_numbers_at_age"), "million fish",
          at_age(fits[[j]]$repOpt$N_apt[, 1, seq_along(yr)]), 1:10)
      }
      # Deterministic weighted posterior means for historical years only.
      mean_series <- function(name, width = 1) {
        per_model <- vapply(fits, function(f) {
          draws <- f$posts[[name]]
          colMeans(matrix(draws, nrow = dim(draws)[1]))[seq_len(length(yr) * width)]
        }, numeric(length(yr) * width))
        at_age(per_model %*% c(0.34, rep(0.165, 4)))
      }
      check(y, "SSB", "thousand t", mean_series("SB_ipt"))
      check(y, "recruitment", "million fish", mean_series("R_ipt"), 1)
      check(y, "natural_mortality_at_age", "per year", mean_series("M_iapt", 10), 1:10)
      # The native posterior gives age 1 and age 2 independently of the
      # reconstruction. Verify the age sums separately for each year.
      n <- subset(y, measure == "numbers_at_age")
      total <- subset(y, measure == "total_numbers")
      stopifnot(nrow(n) == 730L, nrow(total) == 73L,
        all(n$source_type == "derived_source_output"),
        all(n$age_group[n$age == 10L] == "10+"),
        all(n$lwr > 0 & n$lwr < n$value & n$value < n$upr),
        all(total$lwr > 0 & total$lwr < total$value & total$value < total$upr))
      check(subset(n, age == 1), "numbers_at_age", "million fish", mean_series("R_ipt"), 1)
      check(subset(n, age == 2), "numbers_at_age", "million fish", mean_series("R2_ipt"), 2)
      check(total, "total_numbers", "million fish", tapply(n$value, n$year, sum))
      stopifnot(abs(total$value[total$year == 2023] - 6705.020374) < 1e-5,
        abs(n$value[n$year == 2023 & n$age == 10] - 1.822261) < 1e-6)
      # Check 1951 directly from the unfished initial survival, including
      # the 10+ accumulation. Derive the interval on sums of draws.
      initial <- lapply(fits, function(f) {
        h <- f$posts
        surv <- exp(-h$M0_ip[, 1])
        s <- outer(surv, 0:9, "^")
        s[, 10] <- s[, 10] / (1 - surv)
        s * h$initNmult_iap[, , 1] * h$Rinit_ip[, 1]
      })
      prob <- c(0.34, rep(0.165, 4))
      check(subset(n, year == 1951), "numbers_at_age", "million fish",
        matrix(drop(vapply(initial, colMeans, numeric(10)) %*% prob), 1, dimnames = list("1951", NULL)), 1:10)
      raw <- unlist(lapply(initial, rowSums))
      mass <- rep(prob / 2000, each = 2000)
      ord <- order(raw)
      limits <- vapply(c(0.025, 0.975), function(p)
        raw[ord[which(cumsum(mass[ord]) >= p)[1]]], numeric(1))
      stopifnot(abs(limits[1] - total$lwr[total$year == 1951]) < 1e-7,
        abs(limits[2] - total$upr[total$year == 1951]) < 1e-7)

      bt <- read.csv(file.path(dir, "ensOM_meanPars.csv"))$BT
      stopifnot(round(bt, 2) == 84.33, grepl("84.33", p[26], fixed = TRUE))
      check(y, "published_terminal_SSB", "thousand t", c("2023" = bt))
    }
  }
  cat("Atlantic and Pacific assessment checks passed for", length(ids), "events.\n")
}

audit_canadian(read_cases())

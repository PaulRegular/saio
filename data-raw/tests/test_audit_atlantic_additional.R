# Run from the SAIO root with pdftools and source_cache available.
source("data-raw/scripts/shared/read_curation_database.R")
ids <- c("dfo_cod_3pn4rs_2025", "dfo_cod_3ps_2024", "dfo_herring_4tvn_fall_2024",
  "dfo_northern_mackerel_2025", "dfo_sgsl_winter_flounder_2017",
  "dfo_greenland_halibut_2_3klmno_2026_mp", "dfo_yellowtail_flounder_4t_2025",
  "dfo_western_component_pollock_2025_hcr_update", "nafo_american_plaice_3lno_2021",
  "nafo_cod_3no_2021", "nafo_redfish_3m_2024")
files <- c(
  "dfo_cod_3pn4rs/dfo_cod_3pn4rs_2025/assessment.pdf",
  "ck_dfo_morhua_3ps/dfo_cod_3ps_2024/Fs70-5-2026-051-eng.pdf",
  "ck_dfo_gsl_harengus_4t_fall/supporting_sources/dfo_2024_supporting_material_2024-058.pdf",
  "ck_dfo_qc_scombrus_4t/dfo_northern_mackerel_2025/model_repository",
  "dfo_sgsl_winter_flounder_4t/dfo_4t_winter_flounder_2019/dfo_2019_026_winter_flounder_assessment.pdf",
  "dfo_greenland_halibut_2_3klmno/dfo_greenland_halibut_2_3klmno_2025/nafo_sc_report_26_12_2026.pdf",
  "dfo_yellowtail_flounder_4t/dfo_yellowtail_flounder_4t_2025/Science_Advisory_Report_2026_022.pdf",
  NA,
  "nafo_american_plaice_3lno/nafo_american_plaice_3lno_2021/nafo_scr21_035_american_plaice_3lno.pdf",
  "nafo_cod_3no/nafo_cod_3no_2021/nafo_scr21_031_cod3no_2021.pdf",
  "nafo_redfish_3m/nafo_redfish_3m_2024/nafo_scs24_16rev_report.pdf")
pages <- function(j) suppressMessages(pdftools::pdf_text(file.path("source_cache", files[j])))
rows <- function(z) trimws(unlist(strsplit(z, "\n", fixed = TRUE)))

read_cases <- function() {
  read <- .saio_local_tables("database")$read
  tables <- c("inputs", "outputs")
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

check <- function(x, metric, unit, ref, ages = NA, field = "value") {
  z <- x[x$measure == metric, ]
  ref <- as.matrix(ref)
  stopifnot(!is.null(rownames(ref)), ncol(ref) == length(ages), field %in% names(z))
  key <- paste(z$year, z$age)
  cells <- paste(rep(rownames(ref), length(ages)), rep(ages, each = nrow(ref)))
  take <- !is.na(ref)
  at <- match(cells[take], key)
  label <- paste(z$assessment_id[1], metric, field)
  if (anyNA(at) || anyDuplicated(key) || length(at) != nrow(z) ||
      !nrow(z) || !all(z$unit %in% unit)) stop(label, " keys or units")
  bad <- which(xor(is.na(z[[field]][at]), is.na(ref[take])) |
    abs(z[[field]][at] - ref[take]) > 1e-10 * pmax(1, abs(ref[take])))
  if (length(bad)) stop(label, " at year/age ", key[at[bad[1]]],
    " database ", z[[field]][at[bad[1]]], " source ", ref[take][bad[1]],
    " mismatches ", length(bad))
}

# Keep table selection independent of importer page and line offsets.
section <- function(z, n) {
  start <- which(startsWith(z, paste0("Table ", n, ".")))[1]
  next_table <- which(grepl("^Table [0-9]+[.]", z))
  z[start:(min(c(next_table[next_table > start], length(z) + 1)) - 1)]
}
series <- function(year, value) matrix(value, length(year), dimnames = list(year, NULL))

audit_atlantic <- function(db) {
  for (i in seq_along(ids)) {
    x <- db[[i]]$inputs
    y <- db[[i]]$outputs
    p <- if (!i %in% c(4, 7, 8)) pages(i)
    thousand <- "thousand fish"
    catch <- subset(x, type == "catch")
    index <- subset(x, type == "index")
    stock <- subset(x, type == "weight")
    fishery <- subset(x, type == "catch_weight")
    N <- "numbers_at_age"
    B <- "biomass_at_age"
    Fage <- "fishing_mortality_at_age"
    M <- "natural_mortality_at_age"
    W <- "weight_at_age"
    mat <- "maturity_at_age"
    if (i == 1) {
      z <- rows(p[68:87])
      tab <- function(n, cols = 1:10, years = 1973:2024) annual(section(z, n), years, cols)
      check(fishery, W, "kg", tab(24, years = 1974:2024), 2:11)
      check(index, N, "mean numbers per tow", tab(28, 1:11, 1995:2024), 1:11)
      check(catch, N, thousand, tab(30, years = 1974:2024), 2:11)
      check(y, B, "tonnes", tab(32), 2:11)
      check(y, "SSB", "tonnes", tab(32, 12))
      check(y, "total_biomass", "tonnes", tab(32, 11))
      check(y, N, thousand, tab(33), 2:11)
      check(y, "recruitment", thousand, tab(33, 1), 2)
      check(y, Fage, "per_year", tab(35), 2:11)
      check(subset(x, year <= 1983), M, "per_year", tab(36, years = 1973:1983), 2:11)
      check(subset(x, age < 4), M, "per_year", tab(36, 1:2), 2:3)
      check(y, M, "per_year", tab(36, 3:10, 1984:2024), 4:11)
    }
    if (i == 2) {
      yrs <- 1959:2024
      landings <- annual(gsub("[.]", "", p[99:100]), yrs, 1:3)
      for (j in 1:3) {
        measure <- c("total_biomass", "landings_lower_bound", "landings_upper_bound")[j]
        check(catch, measure, "t", landings[, j, drop = FALSE])
      }
      check(catch, N, thousand, annual(p[101:102], 1959:2023, 1:13), 2:14)
      check(x, "condition_index_for_mortality", "standardized condition-index scale",
        annual(p[103:104], yrs, 1))
      surveys <- c("DFO RV Spring", "ERHAPS", "GEAC", "Sentinel Gillnet", "Sentinel Line-trawl")
      years <- list(setdiff(1983:2024, c(2006, 2020, 2023)), 1978:1991, 1998:2005, 1995:2023, 1995:2023)
      for (j in 1:5) {
        ages <- list(2:14, 2:14, 2:14, 4:10, 3:10)[[j]]
        ref <- annual(p[c(105, 106, 106, 107, 108)[j]], years[[j]], seq_along(ages))
        check(subset(index, survey == surveys[j]), N, "survey index (unit unresolved)", ref, ages)
      }
      check(x, mat, "proportion mature", annual(p[109:110], yrs, 1:13), 2:14)
      check(stock, W, "kg/fish", annual(p[111:112], yrs, 1:13), 2:14)
      check(fishery, W, "kg/fish", annual(p[113:114], yrs, 1:13), 2:14)
      # Assessment Summary 2025/007, Table 1. 2025 SSB is projected.
      recent <- subset(y, year >= 2024)
      check(recent, "SSB", "kt", series(2024:2025, c(29.9, 33.2)))
      check(recent, "recruitment", "million fish", series(2024, 36.6), 2)
      check(recent, "Fbar", "per year", series(2024, 0.04))
      check(recent, "Mbar", "per year", series(2024, 0.32))
    }
    if (i == 3) {
      z <- rows(p[33:97])
      yrs <- 1978:2023
      tab <- function(n, cols = 1:10) annual(section(z, n), yrs, cols)
      for (j in 1:4) {
        r <- c("North", "Middle", "South", NA)[j]
        if (j <= 3) for (g in 1:2) {
          zz <- section(z, c(6, 10)[g])
          lines <- grep("^(19|20)[0-9]{2} +[0-9]", zz, value = TRUE)
          stopifnot(length(lines) == 3 * length(yrs))
          block <- lines[seq_along(yrs) + (j - 1) * length(yrs)]
          d <- subset(catch, region == r & fleet == c("Fixed gear", "Mobile gear")[g])
          check(d, N, thousand, annual(block, yrs, 1:10), 2:11)
        }
        d <- subset(y, region %in% r)
        check(d, B, "tonnes", tab(20 + 2 * j), 2:11)
        check(d, N, thousand, tab(21 + 2 * j), 2:11)
        check(d, Fage, "per_year", tab(29 + j), 2:11)
        check(d, "Fbar", "per_year", tab(29 + j, 11))
      }
      check(y, "SSB", "tonnes", tab(28, 11))
    }
    if (i == 4) {
      dir <- file.path("source_cache", files[i])
      csv <- function(name) read.csv(file.path(dir, "csv/2025", paste0(name, ".csv")))
      yrs <- 1969:2025
      data <- csv("Intrants_at_age_2025")
      grid <- function(values, z = data) xtabs(values ~ year + age, data = z)
      check(catch, N, thousand, grid(data$caa_1000), 1:10)
      check(x, mat, "proportion mature", grid(data$prop_mature), 1:10)
      check(stock, W, "kg/fish", grid(data$stock_weight_kg), 1:10)
      check(fishery, W, "kg/fish", grid(data$catch_weight_kg), 1:10)
      check(x, "fecundity_at_age", "eggs per female", grid(data$fecundity), 1:10)
      data_year <- csv("Intrants_2025")
      check(index, "total_egg_production", "trillion eggs", series(data_year$year, data_year$TEP_e12))
      check(catch, "catch_lower_bound", "t", series(data_year$year, data_year$Catch_lwr))
      check(catch, "catch_upper_bound", "t", series(data_year$year, data_year$Catch_upr))
      nm <- as.matrix(read.table(file.path(dir, "data/2025/nm.dat"), skip = 5))[-1, ]
      rownames(nm) <- yrs
      check(x, M, "1/year", nm, 1:10)
      numbers <- csv("N_sd")
      for (j in 1:3) {
        field <- c("value", "lwr", "upr")[j]
        col <- c("Estimate", "Low", "High")[j]
        check(y, N, thousand, grid(numbers[[col]], numbers), 1:10, field)
        for (k in 1:4) {
          d <- csv(c("ssb", "tsb", "rec", "catch.limits")[k])
          m <- c("SSB", "total_biomass", "recruitment", "predicted_catch")[k]
          check(y, m, if (k == 3) thousand else "t", series(d$year, d[[col]]),
            if (k == 3) 1 else NA, field)
        }
      }
      f <- csv("f")
      rownames(f) <- f[[1]]
      check(transform(y, value = round(value, 2)), Fage, "per year",
        f[, -1], 1:10)
    }
    if (i == 5) {
      yrs <- 1973:2016
      for (j in 1:2) {
        d <- list(catch, index)[[j]]
        ref <- annual(p[45 + j], yrs, 1:11)
        check(d, N, thousand, ref, 2:12)
        check(d, "proportion_at_age", "proportion", ref / rowSums(ref), 2:12)
      }
      check(x, mat, "proportion", annual(p[49], yrs, 1:11), 2:12)
      check(stock, W, "kg/fish", annual(p[50], yrs, 1:11), 2:12)
      # Model 2 results on PDF pp. 27-29.
      check(y, "q", "ratio", series("NA", 0.232))
      check(y, "SSB", "tonnes", series(2016, 76270))
      check(y, "total_abundance", "billion fish", series(2016, 3.05))
      check(y, "recruitment", "billion fish", series(2016, c(1.8, 0.7)), 2:3)
    }
    if (i == 6) {
      # Table i.3. Read by column position to preserve missing surveys.
      yrs <- 2011:2025
      lines <- grep("^20[0-2][0-9] +[0-9.]", rows(p[35]), value = TRUE)
      stopifnot(identical(substr(lines, 1, 4), as.character(yrs)))
      surveys <- c("Canada Autumn 2J3K", "Canada Autumn 3LNO", "EU-Spain 3L",
        "EU-Spain 3NO", "EU 3M 0-1400m")
      cuts <- c(5, 32, 54, 72, 90, 120)
      for (j in 1:5) {
        values <- as.numeric(substr(lines, cuts[j], cuts[j + 1] - 1))
        check(subset(index, survey == surveys[j]), "relative_biomass_index",
          "kg per tow", series(yrs, values))
      }
      check(y, "catch_advice", "tonnes", series(2027, 14351))
    }
    if (i == 7) {
      # DFO 2026/022, p. 1, biomass at ages 5+ and F at ages 4-10+.
      for (j in 1:3) {
        check(subset(y, year == 2025), "biomass_age_5plus", "t", series(2025, c(8269, 5666, 10872)[j]),
          field = c("value", "lwr", "upr")[j])
      }
      check(y, "fishing_mortality_age_4_10plus", "per year", series(2023:2025, 0))
    }
    if (i == 8) {
      # DFO 2026/015, pp. 1 and 5-8, survey proxy and harvest control rule.
      check(y, "survey_ssb_3yr_geomean_q_adjusted", "t", series(2025, 28368))
      check(y, "hcr_catch_advice", "t", series(2026, 2999))
      check(y, "hcr_relative_harvest_rate", "proportion", series(2026, 0.11))
    }
    if (i == 9) {
      check(catch, N, thousand, annual(p[33], 1960:2020, 1:11), 5:15)
      check(stock, W, "kg/fish", annual(p[34], 1960:2021, 1:11), 5:15)
      check(x, mat, "proportion", annual(p[35], 1960:2025, 1:11), 5:15)
      m <- ifelse(1960:2020 %in% 1989:1996, 0.53, 0.2)
      check(x, M, "year^-1", matrix(m, 61, 11, dimnames = list(1960:2020, NULL)), 5:15)
      surveys <- c("Canadian autumn RV bottom-trawl survey", "Canadian spring RV bottom-trawl survey",
        "EU-Spain Divisions 3NO spring bottom-trawl survey")
      years <- list(setdiff(1990:2020, c(2004, 2014)), setdiff(1985:2019, c(2006, 2015, 2017)), 1998:2019)
      for (j in 1:3) {
        lines <- grep("^(19|20)[0-9]{2}[.]", rows(p[35 + j]), value = TRUE)
        ref <- annual(sub("[.][59] +", " ", lines), years[[j]], 1:10)
        if (j < 3) {
          # The Canadian VPA tables omit units. Compare overlapping blocks
          # with the Canadian abundance tables explicitly in millions.
          v <- rows(p[c(28, 24)[j]])
          stopifnot(any(grepl("Abundance index (millions)", v, fixed = TRUE)))
          v <- grep("^([5-9]|1[0-4]) +", v, value = TRUE)
          abundance <- t(as.matrix(read.table(text = v)[, -1]))
          yrs <- years[[j]][years[[j]] >= 2000]
          keep <- if (j == 1) yrs %in% 2006:2017 else yrs %in% 2000:2008
          shared <- ref[as.character(yrs[keep]), ]
          stopifnot(all(abs(abundance[keep, ] - shared) < 0.00501))
        }
        check(subset(index, survey == surveys[j]), N,
          if (j < 3) "million fish" else "fish per tow", ref, 5:14)
      }
      v <- grep("^N[[]2021 ", rows(p[39]), value = TRUE)
      stopifnot(all(startsWith(v, paste0("N[2021 ", 6:15, "]"))))
      params <- read.table(text = sub("^N[[]2021 [0-9]+[]]", "", v))
      check(y, "survivors_at_age", thousand, series(2021, params[[1]]), 6:15)
      check(y, "survivors_at_age", thousand, series(2021, params[[2]]), 6:15, "se")
    }
    if (i == 10) {
      # Independent age-column totals from the scans. Weight by year as a
      # second check for misplaced cells. Use hundredths for decimal tables.
      scanned <- function(d, yrs, ages, unit, scale, totals, weighted) {
        v <- xtabs(value ~ year + age, data = d)
        stopifnot(all(d$unit == unit), all(is.finite(d$value)),
          !anyDuplicated(d[c("year", "age")]), nrow(d) == length(yrs) * length(ages),
          identical(rownames(v), as.character(yrs)), identical(colnames(v), as.character(ages)),
          all(abs(colSums(v * scale) - totals) < 1e-6),
          all(abs(colSums(v * scale * (yrs - 1958)) - weighted) < 1e-6))
      }
      scanned(catch,
        1959:2019, 2:12, thousand, 1,
        c(7908, 100927, 369176, 368618, 204143, 89405, 49591, 20367, 13088, 7275, 3936),
        c(272552, 1489892, 4602585, 4476155, 2606566, 1205618, 644347, 323958, 204854, 111587, 68069))
      scanned(fishery,
        1959:2019, 3:12, "kg/fish", 100,
        c(3185, 5443, 8286, 12528, 17999, 24063, 33538, 41716, 46830, 59232),
        c(99283, 166177, 253071, 377382, 537840, 719436, 1007792, 1265892, 1421130, 1872813))
      scanned(subset(index, season == "spring" & grepl("RV", survey)),
        setdiff(1984:2019, 2006), 2:10, "fish per tow", 100,
        c(40454, 32346, 17498, 9746, 5063, 2149, 1426, 1207, 862),
        c(1390007, 1227598, 612047, 328049, 176935, 80334, 61108, 46910, 30741))
      scanned(subset(index, season == "autumn" & grepl("RV", survey)),
        setdiff(1990:2019, 2014), 2:10, "fish per tow", 100,
        c(27516, 14397, 4459, 2383, 1360, 744, 450, 299, 294),
        c(1068179, 595221, 198045, 107257, 62564, 36661, 21153, 13292, 13460))
      check(subset(y, year == 2020), "SSB", "tonnes", series(2020, 7273))
      # Table 4 is raster. The final calendar row (2020) is blank.
      v <- rbind(c(0,1711,13036,5068,6025,3935,1392,757,926,1220,103),
        c(127,1917,2182,1502,1260,1887,1284,485,233,168,100),
        c(22,55,103,44,34,16,9,15,5,6,4))
      rownames(v) <- c(1959, 1989, 2019)
      stopifnot(nrow(catch) == 671, !any(catch$year == 2020))
      check(subset(catch, year %in% rownames(v)), N, thousand, v, 2:12)
      check(subset(index, survey == "Canadian juvenile survey"), N,
        "fish per tow", annual(p[25], 1989:1994, 3:11), 2:10)
      yrs <- 1959:2020
      check(x, mat, "proportion", annual(p[26], yrs, 2:12), 2:12)
      check(x, M, "year^-1", series("NA", rep(0.2, 11)), 2:12)
      check(y, N, thousand, annual(p[28], yrs, 1:11), 2:12)
      check(y, "total_numbers", thousand, annual(p[28], yrs, 12))
      check(y, Fage, "year^-1", annual(p[29], 1959:2019, 1:11), 2:12)
      check(stock, W, "kg/fish", annual(p[30], yrs, 1:10), 3:12)
      check(y, B, "tonnes", annual(p[31], yrs, 1:10), 3:12)
    }
    if (i == 11) {
      beaked <- grep("^STACFIS Catch 2 ", rows(p[154]), value = TRUE)
      v <- scan(text = sub("^STACFIS Catch 2 +", "", beaked), quiet = TRUE)
      stopifnot(length(v) == 9, all(grepl("p. 154", catch$source_reference, fixed = TRUE)))
      check(catch, "total_biomass", "1000 tonnes", series(2015:2023, v))
      # Table 7.1. The common baseline and 2025 SSB are stored once.
      y <- subset(y, year >= 2024)
      base <- subset(y, is.na(scenario))
      check(base, "SSB", "tonnes", series(2024:2025, c(52117, 50199)))
      check(base, "yield", "tonnes", series(2024, 13195))
      check(base, "catch_advice", "tonnes", series(2024, 17503))
      options <- c("F=0", "F0.1=0.0675", "F=M=0.1", "Fstatusquo=0.0585",
        "1.25 TAC", "TAC", "0.75 TAC")
      z <- grep("^202[567] +", rows(p[164]), value = TRUE)
      stopifnot(length(z) == 21, nrow(y) == 46)
      for (j in 1:7) {
        d <- subset(y, scenario == options[j])
        v <- read.table(text = gsub("[()-]", " ", z[1:3 + 3 * (j - 1)]), fill = TRUE)
        stopifnot(all(v[[1]] == 2025:2027), all(as.numeric(v[1, 2:4]) == c(50199, 44661, 59311)))
        for (k in 1:3) {
          field <- c("value", "lwr", "upr")[k]
          check(subset(base, year == 2025), "SSB", "tonnes", series(2025, v[1, k + 1]), field = field)
          check(d, "SSB", "tonnes", series(2026:2027, v[2:3, k + 1]), field = field)
        }
        check(d, "yield", "tonnes", series(2025:2026, v[1:2, 5]))
        check(d, "catch_advice", "tonnes", series(2025:2026, v[1:2, 6]))
      }
    }
    message(ids[i], " passed")
  }
}

audit_atlantic(read_cases())
source("data-raw/tests/test_audit_atlantic_settings.R", local = TRUE)

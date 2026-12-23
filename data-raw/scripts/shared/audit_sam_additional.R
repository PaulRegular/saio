# Independent comparisons against native data and published tables.
# The numbers identify these specific files throughout this audit.
additional_sam_ids <- c(
  "ices_herring_norwegian_spring_2026", # 1
  "ices_haddock_iceland_2026", # 2
  "ices_haddock_rockall_2026", # 3
  "ices_herring_gulf_riga_2026", # 4
  "jrn_afwg_haddock_northeast_arctic_2026", # 5
  "ices_cod_celtic_sea_2026", # 6
  "ices_saithe_northeast_arctic_2026", # 7
  "ices_whiting_west_scotland_2025", # 8
  "ices_whiting_irish_sea_2025_benchmark", # 9
  "ices_cod_faroe_plateau_2025", # 10
  "ices_turbot_north_sea_2025_benchmark", # 11
  "ices_plaice_english_channel_7d_2026", # 12
  "ices_plaice_irish_sea_7a_2026", # 13
  "ices_sole_celtic_7fg_2026", # 14
  "ices_sole_eastern_channel_7d_2026", # 15
  "ices_sole_20_24_2025", # 16
  "ices_plaice_baltic_21_32_2026", # 17
  "ices_haddock_faroe_2025", # 18
  "ices_herring_iceland_summer_2026", # 19
  "ices_haddock_celtic_sea_7b_k_2026", # 20
  "ices_saithe_iceland_2026", # 21
  "ices_saithe_faroe_2025", # 22
  "ices_cod_northern_coastal_2026", # 23
  "ices_cod_west_scotland_2022", # 24
  "ices_herring_west_scotland_ireland_2020", # 25
  "ices_cod_western_baltic_2025", # 26
  "ices_cod_western_baltic_2026", # 27
  "ices_atlantic_wolffish_iceland_2026", # 28
  "ices_cod_west_greenland_inshore_2026", # 29
  "ices_cod_west_greenland_offshore_2026", # 30
  "ices_ling_faroe_5b_2026", # 31
  "ices_her_27_nirs_2026", # 32
  "ices_whg_27_7b_ce_k_2026"  # 33
)

audit_additional_sam <- function(id, db) {
  i <- match(id, additional_sam_ids)
  stopifnot(!is.na(i))
  records <- function(tab) {
    x <- as.data.frame(db[[tab]])
    x[x$assessment_id == id, , drop = FALSE]
  }
  u <- records("inputs")
  o <- records("outputs")
  a <- records("assumptions")
  root <- file.path("source_cache", records("assessments")$stock_id)
  path <- file.path(root, id)
  if (i %in% 9:10) path <- file.path(root, "supporting_sources")
  results <- integer()
  catch <- subset(u, type == "catch" & measure == "numbers_at_age")
  numbers <- subset(o, measure == "numbers_at_age")
  fishing <- subset(o, measure == "fishing_mortality_at_age")
  output <- function(nm, years, v, age = NA, field = "value") {
    z <- subset(o, measure == nm)
    z$value <- z[[field]]
    check(paste("out", nm, field), z, years, age, v)
  }
  check <- function(tag, data, years, ages, reference, tol = 1e-6) {
    idx <- paste(data$year, data$age)
    keys <- paste(years, ages)
    z <- data$value[match(keys, idx)]
    ok <- is.finite(reference)
    err <- abs(z - reference)
    bad <- which(ok & (is.na(z) | err > tol + 1e-8 * abs(reference)))
    stopifnot(length(keys) == length(reference), any(ok), !anyDuplicated(idx), !anyDuplicated(keys))
    if (length(bad)) {
      j <- bad[1]
      stop(id, " ", tag, " at year and age ", keys[j], " has ", z[j], ", expected ", reference[j])
    }
    results[[tag]] <<- sum(ok)
  }
  matrix_check <- function(tag, data, yy, ag, mat, tol = 1e-6) {
    stopifnot(length(yy) * length(ag) == length(mat))
    check(tag, data, rep(yy, times = length(ag)), rep(ag, each = length(yy)), as.vector(mat), tol)
  }

  native <- c(4:13, 16:18, 20, 22, 24, 26)
  if (i %in% native) {
    file <- c("run_model.RData", "run_model.RData", "SAM_Cod_CS_WG2026_model.RData",
              "NEA_saithe_2026_v2/run/model.RData", "model/run/model.RData", "model.RData",
              "run_2025_official/run/model.RData", "tur4_m9/run/model.RData", "run/data.RData",
              "run_model.RData", "run/model.RData", "run__model.RData",
              rep("run/model.RData", 4), "WBCod2025_fitfromweb.rds")[match(i, native)]
    env <- new.env()
    if (i == 26) fit <- readRDS(file.path(path, file)) else {
      load(file.path(path, file), envir = env)
      fit <- env$fit
    }
    d <- if (i == 12) env$dat else fit$data
    cfg <- fit$conf
    yy <- d$years
    ag <- if (i == 12) 1:7 else cfg$minAge:cfg$maxAge
    labels <- list("4" = "GRAHS", "6" = c("FR_OTDEF Q2+3+4", "VAST_IGFS_EVHOE"),
                   "7" = c("FLT13 Norwegian acoustic survey", "FLT14 Norwegian acoustic survey"),
                   "10" = c("FO-GFS-Q3", "FO-GFS-Q1"), "11" = c("BTS+COAST", "BSAS"),
                   "12" = c("UK BTS", "FR GFS"), "13" = c("UK BTS-Q3", "NIGFS-WIBTS-Q1", "NIGFS-WIBTS-Q4"),
                   "18" = c("FO-GFS-Q3", "FO-GFS-Q1"), "26" = c("BITS Q4", "BITS Q1", "FEJUCS"))[[as.character(i)]]
    if (is.null(labels)) labels <- attr(d, "fleetNames")[-1]
    for (j in seq_along(d$fleetTypes)) {
      k <- which(d$aux[, "fleet"] == j & is.finite(d$logobs))
      obs <- if (j == 1) catch else
        subset(u, type == "index" & survey == labels[j-1] & measure %in% c("numbers_at_age", "relative_biomass_index", "total_biomass", "index_by_age_group"))
      age <- if (all(is.na(obs$age))) NA else d$aux[k,"age"]
      check(paste0("fleet", j), obs, d$aux[k, "year"], age, exp(d$logobs[k]))
      if (j > 1) stopifnot(all(abs(obs$sampling_time - d$sampleTimes[j]) <= 1e-6, na.rm = TRUE))
    }
    series <- c(stockMeanWeight="weight", catchMeanWeight="catch_weight", propMat="maturity", natMor="M",
                landFrac="landings_fraction_at_age", landMeanWeight="landings_weight_at_age",
                disMeanWeight="discard_weight_at_age", propF="fraction_F_before_spawning", propM="fraction_M_before_spawning")
    for (nm in names(series)) {
      rows <- if (nm %in% names(series)[1:4]) {
        subset(u, type == series[nm] & (type != "catch_weight" | measure == "weight_at_age"))
      } else subset(u, measure == series[nm])
      if (i == 11 && !nm %in% names(series)[1:4]) next
      stopifnot(nrow(rows) > 0)
      z <- d[[nm]]
      years <- yy[seq_len(nrow(z))]
      if (all(is.na(rows$year))) {
        dim(z) <- dim(z)[1:2]
        stopifnot(all(apply(z, 2, function(v) length(unique(v)) == 1)))
        z <- z[1, ]
        years <- NA
      }
      matrix_check(nm, rows, years, ag, z)
    }
    if (i != 12) {
      fb <- a$value[a$setting %in% c("Fbar_ages", "Fbar_age_range")]
      stopifnot(length(fb) == 1, endsWith(chartr("\u2013", "-", fb), paste(cfg$fbarRange, collapse = "-")))
    }
    if (i == 7) {
      doc <- xml2::read_html(file.path(path, "NEA_saithe_2026_v2/res/xxx-00-00.00.00_tab1.html"))
      rows <- xml2::xml_find_all(doc, "//tr[count(td)=13]")
      values <- t(vapply(rows, function(row)
        suppressWarnings(as.numeric(xml2::xml_text(xml2::xml_children(row)))), numeric(13)))
      values <- values[is.finite(values[,1]), ]
      stopifnot(setequal(values[,1], yy))
      for (k in 1:4) for (l in 1:3) {
        output(c("recruitment", "SSB", "Fbar", "total_biomass")[k], values[,1], values[,1+(k-1)*3+l],
               if (k == 1) 3 else NA, c("value","lwr","upr")[l])
      }
    }
    if (!i %in% c(12,17)) {
      # Omit unpublished cells. Western Baltic cod reports F for ages 5-7 as a single group.
      N <- t(exp(fit$pl$logN))
      if (i == 26) N[nrow(N),1] <- NA
      matrix_check("N", numbers, yy, ag, N, if (i == 5) .5 else 1e-6)
      fm <- matrix(0, length(yy), length(ag))
      kk <- cfg$keyLogFsta[1,] >= 0
      fm[,kk] <- t(exp(fit$pl$logF[cfg$keyLogFsta[1,kk]+1,,drop=FALSE]))
      fy <- if (i == 5) yy[-length(yy)] else yy
      if (i == 16) fm[,1] <- NA
      if (i == 26) {
        fishing$age[fishing$age_group %in% "5-7"] <- 5
        fm[,7:8] <- NA
      }
      matrix_check("F", fishing, fy, ag,
                   fm[seq_along(fy), ], if (i == 5) .0005 else 1e-6)
      ss <- fit$sdrep$value
      keys <- c(SSB="logssb", recruitment="logR", Fbar="logfbar")
      if (i != 7) for (nm in names(keys)) {
        oo <- subset(o,measure==nm)
        v <- exp(ss[names(ss) == keys[nm]])
        stopifnot(length(v) == length(yy))
        age <- if (all(is.na(oo$age))) NA else min(ag)
        if (i == 26 && nm == "recruitment") {
          age <- 1
          v <- N[,2]
        }
        if (i == 5 && nm == "Fbar") v <- head(v, -1)
        tol <- if (!i %in% c(5,7,16,20)) 1e-6 else if (nm == "Fbar") .0005 else .5
        check(nm, oo, yy[seq_along(v)], age, v, tol)
      }
    }
  }

  if (i %in% c(2, 19, 21)) {
    html <- list.files(path, "tables.*html$", full.names = TRUE)
    lines <- readLines(html, warn = FALSE)
    widgets <- grep('<script type="application/json"', lines, fixed = TRUE, value = TRUE)
    read_table <- function(j) {
      json <- sub('</script>.*', '', sub('^.*?data-for="[^"]+">', '', widgets[j], perl = TRUE))
      widget <- jsonlite::fromJSON(json, simplifyMatrix = FALSE)$x
      cols <- xml2::xml_text(xml2::xml_find_all(xml2::read_html(widget$container), "//th"))
      setNames(as.data.frame(widget$data), cols)
    }
    map <- c(catch = 5, catch_weight = 6, weight = 8, maturity = 9, "IS-SMB" = 10, "IS-SMH" = 11,
             "IS-Her-Aco-4Q/1Q" = 13, N = 14, F = 15)
    selected <- switch(as.character(i), "2" = c(1:6,8:9), "19" = c(1:4,7:9), c(1,3:5,8:9))
    for (nm in names(map)[selected]) {
      target <- switch(nm, N = subset(o, measure == "numbers_at_age"),
                       F = subset(o, measure == "fishing_mortality_at_age"),
                       subset(u, type == nm | survey %in% nm))
      x <- read_table(map[nm])
      if (i == 2 && nm == "catch_weight") x <- subset(x, Year <= 2025)
      ag <- as.numeric(names(x)[-c(1:3)])
      matrix_check(nm, target, x$Year, ag, as.matrix(x[-c(1:3)]))
    }
    if (i != 21) {
      x <- read_table(2)
      output("recruitment", x$Year, x$Recruitment, if (i == 2) 1 else 2)
      output("SSB", x$Year, x$SSB)
      if (i == 19) output("Fbar", x$Year, x$F)
    }
    if (i == 2) {
      w <- subset(u, measure == "weight_at_age")
      stopifnot(nrow(w) == 1140, all(w$basis == "g_per_fish"), all(w$unit == "g per fish"))
    }
  }

  if (i %in% c(1, 3, 28, 29, 30)) {
    if (i == 3) path <- file.path(path, "extracted_tables")
    if (i %in% 29:30) path <- "source_cache/shared/ices_greenland_cod_2026"
    csv <- function(f) read.csv(file.path(path, paste0(f, ".csv")), check.names = FALSE)
    if (i == 1) {
      x <- subset(csv("wgwide_2026_age_tables"), year >= 1988 & age >= 2)
      for (nm in c("4.4.3.1", "4.5.1.2", "4.5.1.3")) {
        v <- subset(x, table_id == nm)
        check(switch(nm, "4.4.3.1" = "catch", "4.5.1.2" = "N", "F"),
              switch(nm, "4.4.3.1" = catch, "4.5.1.2" = numbers, fishing), v$year, v$age, v$value)
      }
    }
    if (i %in% c(3,28)) {
      files <- if (i == 3) c(catch = "table_8_7_catch_numbers", N = "table_8_16_numbers_at_age",
                             F = "table_8_17_fishing_mortality_at_age") else
        c(catch = "catch_numbers", N = "stock_numbers", F = "fishing_mortality", weight = "stock_weight",
          maturity = "maturity", catch_weight = "catch_weight", SMB = "spring_survey_index", SMH = "autumn_survey_index")
      for (nm in names(files)) {
        x <- csv(if (i == 3) files[nm] else paste0(files[nm], "_at_age_2026"))
        if (i == 28 && nm == "catch") x <- subset(x, !Year %in% 1981:1997)
        cols <- grep("^[0-9]+$", names(x))
        target <- switch(nm, catch = catch, N = numbers, F = fishing, subset(u, type == nm | grepl(nm, survey)))
        matrix_check(nm, target, x[[1]], as.numeric(names(x)[cols]), as.matrix(x[cols]))
      }
    }
    x <- csv(switch(as.character(i), "1" = "wgwide_2026_summary", "3" = "table_8_18_summary",
                    "30" = "west_offshore_summary_2026", "assessment_summary_2026"))
    cols <- switch(as.character(i), "1" = c(2,5,9), "3" = c(3,6,9), "28" = c(12,6,9), c(3,6,10))
    output("recruitment", x[[1]], x[[cols[1]]], switch(as.character(i), "3" = 1, "28" = 4, 2))
    output("SSB", x[[1]], x[[cols[2]]])
    if (i == 28) x <- subset(x, Year <= 2025)
    output("Fbar", x[[1]], x[[cols[3]]])
    if (i %in% 29:30) output("total_catch", x$year, x$total_catch)
  }
  sag <- c("12" = "ices_sag_2026_key_22484.xml", "15" = "ICES_SAG_StockXml_22546.xml",
           "21" = "ices_sag_2026_stockdata.xml", "31" = "ICES_SAG_23735.xml", "33" = "stock_graphs_23780.xml")
  if (i %in% names(sag)) {
    doc <- xml2::read_xml(file.path(path, sag[as.character(i)]))
    get <- function(key) as.numeric(xml2::xml_text(xml2::xml_find_all(doc, paste0("//Fish_Data/", key))))
    age <- switch(as.character(i), "33" = 0, "21" = 3, "31" = 3, 1)
    keys <- c(recruitment = "Recruitment", SSB = "StockSize", Fbar = "FishingPressure")
    for (nm in names(keys)) {
      for (field in c("value", "lwr", "upr")) {
        if (i == 15 && nm == "Fbar" && field != "value") next # Printed interval instead of SAG.
        v <- get(paste0(switch(field, value = "", lwr = "Low_", upr = "High_"), keys[nm]))
        k <- if (i == 31) get("Year") <= 2025 else TRUE
        output(nm, get("Year")[k], v[k], if (nm == "recruitment") age else NA, field)
      }
    }
  }

  reports <- c("14"="22 - Sole in 7fg.pdf", "15"="sole_7d_report_extract.txt",
             "17"="WGBFAS_2026.pdf", "23"="AFWG 2026 Report.pdf", "25"="HAWG_2020.pdf",
             "27"="wgbfas_2026_report.txt", "31"="WGDEEP_2026_ling_5b_section.txt",
             "32"="hawg_2026_irish_sea_tables.txt", "33"="wgcse_2026_whiting_7bc_ek.txt")
  if (i %in% names(reports)) {
    if (i == 23) path <- "source_cache/ck_ices_afwg_morhua_coastnor_1_2/assessment_2026"
    f <- file.path(path, reports[as.character(i)])
    lines <- if (grepl("pdf$", f)) unlist(strsplit(pdftools::pdf_text(f), "\n")) else readLines(f, warn = FALSE)
    lines <- gsub("[[:space:]]+", " ", trimws(lines))
    # Locate a known first row and require all subsequent years in order.
    table_years <- function(start, end) {
      k <- which(startsWith(lines, start))[1]
      yrs <- as.integer(substr(start, 1, 4)):end
      z <- lines[k:min(length(lines), k + 3*length(yrs))]
      z <- z[grepl("^[12][0-9]{3} ", z)][seq_along(yrs)]
      stopifnot(identical(as.integer(substr(z, 1, 4)), yrs))
      t(vapply(strsplit(z, " "), function(r) as.numeric(r), numeric(length(strsplit(z[1], " ")[[1]]))))
    }
    by_age <- function(tag, target, start, ages, end = 2025) {
      x <- table_years(start, end)
      matrix_check(tag, target, x[,1], ages, x[,seq_along(ages)+1])
    }
    annual <- function(start, cols, rec_age, end = 2025) {
      x <- table_years(start, end)
      output("recruitment", x[,1], x[,cols[1]], rec_age)
      output("SSB", x[,1], x[,cols[2]])
      output("Fbar", x[,1], x[,cols[3]])
    }
    if (i %in% c(14,15,25)) {
      # Age runs down the page. Read the first block of years for each age.
      block <- function(tag, target, first, start, width, ages) {
        z <- gsub("+ ", " ", lines[nzchar(lines)], fixed = TRUE)
        z <- z[which(startsWith(z, first))[1] + 0:15]
        z <- z[grepl("^[0-9]{1,2} ", z)][seq_along(ages)]
        x <- vapply(strsplit(z, " "), function(row) as.numeric(row), numeric(width+1))
        stopifnot(all(x[1,] == ages))
        matrix_check(tag, target, start + seq_len(width)-1, ages, x[-1,,drop=FALSE])
      }
      if (i == 14) {
        block("catch", catch, "1 0 0 0 0 0 0 0 0 0 0 0 0 0", 1971, 13, 1:10)
        block("N", numbers, "1 8897 4585", 1971, 13, 1:10)
        block("F", fishing, "1 0.003 0.003 0.003", 1971, 13, 1:10)
        annual("1971 6103 8897", c(3,9,15), 1)
      } else if (i == 15) {
        block("catch", catch, "1 375 0 59", 1982, 14, 1:11)
        block("N", numbers, "1 14495 21738", 1982, 13, 1:11)
        block("F", fishing, "1 0.01 0.009", 1982, 13, 1:11)
      } else {
        block("catch", subset(catch, fleet == "Catch 6aN"), "1 6496 15616", 1957, 11, 1:9)
        block("N", numbers, "1 1621420.73", 1957, 6, 1:9)
        block("F", subset(fishing, region == "ICES Division 6.a North"), "1 0.01300610", 1957, 6, 1:9)
        annual("1957 1621421", c(2,4,6), NA, 2019)
      }
    }
    if (i == 17) {
      by_age("N", numbers, "2002 218011 54181", 1:7)
      by_age("F", fishing, "2002 0.01 0.205", 1:7)
      annual("2002 165073 218010", c(3,6,9), 1)
    }
    if (i == 23) {
      by_age("catch", catch, "1994 13 115", 2:10)
      by_age("N", numbers, "1994 81335 34689", 2:10)
      by_age("F", fishing, "1994 0.000 0.005", 2:10)
      annual("1994 34689 27384", c(2,5,8), 3)
    }
    if (i == 27) {
      # Table 2.3.15 prints four missing catches as zero. Two other
      # catches differ from the values used in WBCod2026 (thousand fish).
      x <- table_years("1985 5703 9638", 2025)
      key <- paste(catch$year, catch$age)
      stopifnot(setequal(key[is.na(catch$value)], c("2023 6", "2024 6", "2025 5", "2025 6")),
                x[x[,1] == 2022, 3] == 198, x[x[,1] == 2024, 8] == 0,
                all(x[x[,1] >= 2023, 7] == 0), x[x[,1] == 2025, 6] == 0)
      x[x[,1] == 2022, 3] <- 197
      x[x[,1] == 2024, 8] <- 1
      x[x[,1] >= 2023, 7] <- NA
      x[x[,1] == 2025, 6] <- NA
      matrix_check("catch", catch, x[,1], 1:7, x[,-1])
      by_age("N", numbers, "1985 448372 52079", 0:7)
      # The printed series is rounded F. Ages 5–7+ have a shared state.
      fishing$age[fishing$age_group %in% "5-7+"] <- 5
      f <- table_years("1985 0.095 0.529", 2025)
      matrix_check("F", fishing, f[,1], 1:5, f[,-1], tol = 0.0005)
      annual("1985 52079 25467", c(2,5,8), 1, 2026)
    }
    if (i == 31) {
      by_age("catch", catch, "1996 4.61 78.35", 3:12)
      by_age("N", numbers, "1996 1525 1973", 3:12)
      by_age("F", fishing, "1996 0.003 0.015", 3:12)
    }
    if (i == 32) {
      # Grouped thousands in HAWG Table 8.2.1.2.
      stopifnot(any(startsWith(lines, "1 5 840 5 050 5 100 1 305 1 168 2 429")))
      check("catch", catch, 1980:1985, 1, c(5840,5050,5100,1305,1168,2429))
      doc <- xml2::read_html(file.path(path, "ices_sag_source_data_2026_her_27_nirs.html"))
      rows <- xml2::xml_find_all(doc, "//tr[count(td)=15]")
      x <- t(vapply(rows, function(row)
        suppressWarnings(as.numeric(xml2::xml_text(xml2::xml_children(row)))), numeric(15)))
      x <- x[x[,1] %in% 1980:2025, ]
      stopifnot(nrow(x) == 46)
      output("recruitment", x[,1], x[,3], 1)
      output("SSB", x[,1], x[,9])
      output("Fbar", x[,1], x[,14])
      output("total_catch", x[,1], x[,12])
    }
    if (i == 33) {
      by_age("catch", catch, "1999 5370.0 20744.1", 0:7)
      by_age("N", numbers, "1999 1987943 294711", 0:7)
      by_age("F", fishing, "1999 0.007 0.081", 0:7)
    }
  }

  out <- grepl("^out |^(N|F|Z|SSB|Fbar|recruitment)$", names(results))
  stopifnot(sum(results[out]) > 0, i %in% 29:30 || sum(results[!out]) > 0)
  data.frame(assessment_id = id, inputs = sum(results[!out]), outputs = sum(results[out]),
             fbar_setting = i %in% setdiff(native, 12))
}

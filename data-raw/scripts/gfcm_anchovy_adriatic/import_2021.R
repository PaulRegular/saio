source("data-raw/scripts/shared/gfcm_forms.R")

adriatic_anchovy <- function() {
  z <- gfcm_form("gfcm_anchovy_adriatic", "ANE_GSA_17-18", "Mediterranean Sea",
                 2019, "benchmark", "SAM", "FLSAM 2.1.1", 2020)
  years <- 2000:2019
  x <- z$lines(26:27)
  headers <- grep("^Age/Year ", x)
  # Catch and tuning tables are arranged by age across one or two year panels.
  panel <- function(i, ages, years) {
    header <- scan(text = sub("^Age/Year ", "", x[headers[i]]), quiet = TRUE)
    if (i == 1) header[header == 2203] <- 2003
    stopifnot(identical(as.integer(header), years))
    cells <- x[headers[i] + seq_along(ages)]
    if (i == 8) {
      # In the 2017 and 2018 columns, EchoEast has no age-2 observation.
      stopifnot(cells[3] == "2 1846 1531 1875 15772 1716")
      cells[3] <- "2 1846 1531 1875 15772 NA NA 1716"
    }
    mat <- as.matrix(read.table(text = cells))
    stopifnot(all(mat[,1] == ages), ncol(mat) == length(years) + 1L)
    t(mat[,-1])
  }
  stopifnot(length(headers) == 8L)
  two_panels <- function(i, ages) rbind(panel(i, ages, 2004:2009), panel(i+1, ages, 2010:2014))
  catch <- rbind(panel(1, 0:2, 2000:2009), panel(2, 0:2, 2010:2019))
  # The Lsurvey heading contradicts both the full age table and the model.
  ls <- panel(7, 0:1, 2015:2019)
  original <- as.matrix(read.table(text = grep("^201[5-9] ", z$lines(18), value = TRUE)))
  stopifnot(all(ls == original[,3:4]), "Lsurvey -1 3 3" %in% z$lines(24))
  bio <- as.matrix(read.table(text = z$lines(7)[3:6]))
  stopifnot(all(bio[,1] == 0:3))
  mat <- z$matrix_input
  inputs <- rbind(
    mat(catch, years, 0:2, "catch", "Table 6.1.3.1", notes = "Age 2+. Includes reported discards.",
        transformation = "Header 2203 read as 2003 in the 2000-2009 panel."),
    mat(two_panels(3,0:1), 2004:2014, 0:1, "index", "Table 6.1.4.1", "MEDIAS GSA 17 West"),
    mat(two_panels(5,1:2), 2004:2014, 1:2, "index", "Table 6.1.4.2", "MEDIAS GSA 18 East and West"),
    mat(ls, 2015:2019, 1:2, "index", "Tables 6.1.4.3 and 4.1.1.1.6", "MEDIAS Lsurvey",
        transformation = "Rows labelled 0 and 1 placed at ages 1 and 2 as verified against the full table and FLSAM slots."),
    mat(panel(8,0:2,2013:2019), 2013:2019, 0:2, "index", "Table 6.1.4.4", "MEDIAS EchoEast 17"),
    z$input("M","natural_mortality_at_age","per_year",NA,0:3,bio[,2],"yr-1","Table 2-2.2"),
    z$input("maturity","maturity_at_age","proportion",NA,0:3,bio[,3],"proportion","Table 2-2.2"))
  rows <- grep("^20[01][0-9] ", z$lines(28:29), value = TRUE)
  b <- as.matrix(read.table(text = rows[1:20]))
  f <- as.matrix(read.table(text = rows[21:40]))
  stopifnot(length(rows) == 40L, all(f[,1] == years))
  outputs <- z$sam(cbind(b, f[,c(2:4,8:10)]), years, "Table 6.1.5.1", 0, "1",
                   "Fbar is age 1 per configuration and results text. See review for header conflict.")
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","Annual SAM. Single catch fleet, ages 0-2+, 2000-2019.","Section 6.1.2"),
    a("F","process","Correlated random walks. Ages 1 and 2+ share an F state and variance. Fbar age 1.","Section 6.1.2"),
    a("N","process","Random walk recruitment. Age 0 has separate variance from ages 1 and 2+.","Section 6.1.2"),
    a("catch","likelihood","Lognormal with shared variance across ages.","Section 6.1.2"),
    a("index","likelihood","Independent lognormal errors with distinct variances by survey and age.","Section 6.1.2"),
    a("q","grouping","Separate by survey. Share ages 1-2 for GSA 18 and Lsurvey. Separate ages elsewhere.","Section 6.1.2"),
    a("index","timing","GSA 17 West and EchoEast in September. GSA 18 in summer. Lsurvey June-July.","Section 6.1.1"),
    a("M","schedule","Fixed unsexed vector. Age 3 reported beyond the fitted grid.","Table 2-2.2"),
    a("biology","weights","unknown","Section 6.1.3"))
  gfcm_records(z,inputs,outputs,assumptions)
}
added <- adriatic_anchovy()

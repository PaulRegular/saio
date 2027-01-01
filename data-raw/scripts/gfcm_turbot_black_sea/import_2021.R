source("data-raw/scripts/shared/gfcm_forms.R")

black_sea_turbot <- function() {
  z <- gfcm_form("gfcm_turbot_black_sea", "TUR_GSA_29", "Black Sea",
                 2020, "update", "SAM", "FLSAM", 2019)
  years <- 1950:2020
  totals <- scan(text = paste(z$lines(21)[7:24], collapse = " "), quiet = TRUE)
  totals <- matrix(totals, ncol = 2, byrow = TRUE)
  totals <- totals[order(totals[,1]),]
  stopifnot(all(totals[,1] == years))
  x <- grep("^(19|20)[0-9]{2} ", z$lines(21:23), value = TRUE)
  x <- as.matrix(read.table(text = tail(x, 142)))
  stopifnot(all(x[,1] == rep(years,2)))
  # Digit strings in long survey cells wrap onto the line below in the PDF.
  # Rejoin them only in the specific columns identified on each page.
  survey <- function(page, name, ages, first, last, season = "", wrap = list()) {
    lines <- z$lines(page)
    for (yr in names(wrap)) {
      j <- which(startsWith(lines, paste0(yr," ")))
      y <- strsplit(lines[j], " ")[[1]]
      tail <- strsplit(lines[j+1], " ")[[1]]
      col <- 1L + wrap[[yr]]
      stopifnot(length(col) == length(tail), all(grepl("^(E-)?[0-9]+$",tail)))
      y[col] <- paste0(y[col],tail)
      lines[j] <- paste(y, collapse = " ")
    }
    raw <- grep("^(19|20)[0-9]{2} ", lines, value = TRUE)
    data <- as.matrix(read.table(text = raw))
    stopifnot(identical(as.integer(data[,1]), first:last))
    z$matrix_input(data[,-1], first:last, ages, "index", paste("Table", page - 18), name,
      season = season, notes = "Reported survey age headings retained. Exact timing and absolute scale unresolved.")
  }
  mat <- scan(text = sub("^Maturity ", "", grep("^Maturity ",z$lines(6),value=TRUE)), quiet=TRUE)
  M <- scan(text = sub("^Constant M ", "",z$lines(24)[1]), quiet=TRUE)
  stopifnot(length(mat) == 10L, length(M) == 10L)
  inp <- z$matrix_input
  inputs <- rbind(
    z$input("catch","catch_biomass","biomass",years,NA,totals[,2],"t","Table 4","Total",
            notes = "Reported total including estimated IUU catches."),
    inp(x[1:71,-1],years,1:10,"catch","Table 5"),
    inp(x[72:142,-1],years,1:10,"catch_weight","Table 6",notes = "Shared stock and catch weights."),
    z$input("M","natural_mortality_at_age","per_year",NA,1:10,M,"yr-1","Section 6.1.3"),
    z$input("maturity","maturity_at_age","proportion",NA,1:10,mat,"proportion","Table 2.2-1",
            sex = "female",notes = "Caption names 1950-2018. No distinct 2019-2020 schedule reported."),
    survey(25,"Ukraine West",1:10,1989,2007),
    survey(26,"Ukraine East",1:10,1989,2006),
    survey(27,"Turkey East autumn",0:9,1991,2020,"autumn", list("2019"=1:10,"2020"=1:5)),
    survey(28,"Turkey East spring",0:9,1991,2020,"spring", list("2019"=1:10)),
    survey(29,"Romania spring",1:7,2010,2020,"spring"),
    survey(30,"Romania autumn",1:9,2009,2020,"autumn"),
    survey(31,"Bulgaria spring",1:10,2006,2020,"spring", list("2019"=1:9,"2020"=2:10)),
    survey(32,"Bulgaria autumn",1:11,2006,2020,"autumn", list("2019"=c(1:9,11),"2020"=1:11)))
  # Table 6 has no age-1 weight for 55 years. The schema omits missing
  # biological values but retains explicit gaps in the survey observations.
  stopifnot(sum(inputs$type == "catch_weight" & is.na(inputs$value)) == 55L)
  inputs <- inputs[inputs$type != "catch_weight" | !is.na(inputs$value), ]
  data <- as.matrix(read.table(text = grep("^(19|20)[0-9]{2} ",z$lines(40:42),value = TRUE)))
  outputs <- z$sam(data, years, "Table 17", 2, "4-8",
    "Recruitment labelled age 2. Fbar ages 4-8 per settings and Table 15. See review for conflict.")
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","Annual SAM, 1950-2020. Input ages 1-10. Last age aggregated in model.","Section 6.1"),
    a("catch","coverage","Includes estimated IUU. For 2019-2020 no Georgian data and Russian landings allocated using Ukrainian age structure.","Sections 6.1.1 and 6.1.3"),
    a("index","timing","Turkey East spring January-June and autumn July-December. Irregular Ukrainian survey dates. Romania and Bulgaria split by season.","Section 4"),
    a("M","schedule","Fixed at 0.19 per year, both sexes.","Section 6.1.1"),
    a("biology","weights","Shared catch and stock weight matrix. Female maturity schedule.","Section 6.1.3"),
    a("biology","spawning","One quarter of F and M before spawning.","PDF p. 32"),
    a("F","summary","Fbar ages 4-8.","Table 15 and PDF p. 32"),
    a("q","grouping","unknown","Section 6.1.2"))
  gfcm_records(z,inputs,outputs,assumptions)
}
added <- black_sea_turbot()

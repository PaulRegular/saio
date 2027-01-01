source("data-raw/scripts/shared/gfcm_forms.R")

red_mullet_panels <- function(path) {
  # Page 28, Figure 5.1.6-3. Offset and length of the vector graphics stream
  # are specific to the checked PDF. The blue line is the retained XSA run.
  con <- file(path,"rb")
  on.exit(close(con))
  seek(con,1373530)
  page <- rawToChar(memDecompress(readBin(con,"raw",3814), type = "gzip"))
  page <- gsub("\r","",page)
  blue <- strsplit(page,"0.31 0.506 0.741 RG",fixed = TRUE)[[1]]
  stopifnot(length(blue) == 7)
  # Alternate paths are legend samples. Use the plot rectangles and axis
  # labels for calibration. Years 1990-2020 are at the 31 point centres.
  panel <- function(j, rectangle, maximum) {
    stopifnot(grepl(paste(rectangle,"re"), page, fixed = TRUE))
    limits <- scan(text = rectangle, quiet = TRUE)
    v <- strsplit(blue[j],"\nS\n")[[1]][1]
    xy <- read.table(text = grep(" [ml]$",strsplit(v,"\n")[[1]],value = TRUE))
    stopifnot(nrow(xy) == 31, max(abs(xy[,1] - limits[1] - ((1:31)-.5)*limits[3]/31)) < .15)
    (xy[,2] - limits[2]) / limits[4] * maximum
  }
  list(fbar = panel(2,"83.763 606.14 332.1 133.84",1.4),
       ssb = panel(4,"90.528 397.49 320.78 129.76",14000),
       recruits = panel(6,"99.435 176.57 317.82 129.81",8e6))
}

black_sea_red_mullet <- function() {
  z <- gfcm_form("gfcm_red_mullet_black_sea","MUT_GSA_29","Black Sea",
                 2020,"update","XSA","Turkish tuning with M vector")
  years <- 1990:2020
  lines <- grep("^(19|20)[0-9]{2} [0-9]", z$lines(21:23), value = TRUE)
  stopifnot(length(lines) == 79)
  x <- as.matrix(read.table(text = lines[1:74]))
  survey <- as.matrix(read.table(text = lines[75:79]))
  mat <- as.matrix(read.table(text = grep("^[0-6] ",z$lines(22),value = TRUE)))
  stopifnot(all(x[,1] == c(years,years,2009:2020)), all(survey[,1] == 2016:2020),
            all(mat[,1] == 0:6))
  M <- scan(text = sub("^NM ","", grep("^NM ",z$lines(22),value = TRUE)),quiet = TRUE)
  stopifnot(length(M) == 7L)
  inp <- z$matrix_input
  inputs <- rbind(
    inp(x[1:31,-1],years,0:6,"catch","Table 5.1.3-1",
        notes = "Age 6+. Ukraine and Russian Federation catches excluded by the assessment."),
    inp(x[32:62,-1],years,0:6,"catch_weight","Table 5.1.3-2"),
    z$input("maturity","maturity_at_age","proportion",NA,0:6,mat[,2],"proportion","Table 5.1.3-3"),
    z$input("M","natural_mortality_at_age","per_year",NA,0:6,M,"yr-1","PDF p.22 Table 5.1.3-1 NM vector"),
    inp(x[63:74,-1],2009:2020,0:6,"index","Table 5.1.4","Turkey commercial CPUE","fish/h",
        notes = "2009-2013 uses the combined catch age distribution."),
    inp(survey[,-1],2016:2020,0:4,"index","Table 5.1.4-1","Turkey East trawl","fish/h",
        season = "autumn"))
  plot <- red_mullet_panels(z$path)
  output <- function(type,measure,value,unit,panel,age = NA,ages = "",precision) {
    z$output(type,measure,years,value,unit,paste("PDF p.28 Figure 5.1.6-3",panel,"blue M vector"),
             age,ages,source = "digitized",notes = paste("Turkish tuning only. Rounded to",precision))
  }
  outputs <- rbind(
    output("mortality","Fbar",round(plot$fbar,2),"yr-1","Fbar",ages = "1-4",precision = "0.01 per year."),
    output("biomass","SSB",round(plot$ssb,-1),"t","SSB",precision = "10 t."),
    output("recruitment","recruitment",round(plot$recruits,-4),"thousand fish","Rec",age = 0,
           precision = "10000 thousand fish."))
  stopifnot(round(mean(tail(plot$fbar,3)),2) == .81)
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","Ages 0-6+, 1990-2020. Excludes migratory fish represented by Ukrainian and Russian catches.","Sections 2 and 5.1.3"),
    a("population","method","Trend assessment only. XSA rage 1, qage 3, fse 2, shrinkage 5 years and 2 ages.","Section 5.1.4"),
    a("index","tuning","Turkish commercial and Turkey East autumn scientific indices. Bulgarian survey sensitivity excluded.","Section 5.1.3"),
    a("index","timing","unknown","Section 5.1.3 gives autumn for the scientific index."),
    a("M","schedule","2017 CnW vector retained across years.","Section 5.1.3 and PDF p.22"),
    a("biology","stock_weight","unknown","Section 5.1.3"),
    a("F","summary","Mean over ages 1-4. Reported 2018-2020 average 0.81.","Figure 5.1.6-4 and accompanying text"))
  gfcm_records(z,inputs,outputs,assumptions)
}
added <- black_sea_red_mullet()

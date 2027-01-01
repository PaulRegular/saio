source("data-raw/scripts/shared/gfcm_forms.R")

whiting_panels <- function(path) {
  # Native 1003 by 1041 JPEG, image 127 in the checked PDF. Pixel coordinates
  # start at zero. Grid lines and ticks are outside the dark curve threshold.
  con <- file(path, "rb")
  on.exit(close(con))
  seek(con, 1231738)
  img <- jpeg::readJPEG(readBin(con, "raw", 74403))
  if (length(dim(img)) == 3L) img <- img[,,1]
  stopifnot(all(dim(img) == c(1041,1003)))
  # Year ticks at x = 324.5, 614.3 and 904.2 for 2000, 2010 and 2020.
  x <- 324.5 + (1994:2020 - 2000) * 28.985
  panel <- function(rows, lo, hi, a, b) {
    # Extend the two straight segments meeting at a year to the tick centre.
    # Average their readings. Use just the interior segment at the two ends.
    y <- vapply(x, function(px) {
      sides <- if (px == x[1]) 1 else if (px == x[27]) -1 else c(-1,1)
      mean(vapply(sides, function(side) {
        cols <- round(px) + side * (4:21)
        center <- vapply(cols, function(j) median(rows[img[rows+1,j+1] < .45]), numeric(1))
        stopifnot(sum(is.finite(center)) >= 16)
        unname(coef(lm(center ~ I(cols - px)))[1])
      }, numeric(1)))
    }, numeric(1))
    a + (b - a) * (lo - y) / (lo - hi)
  }
  list(recruits = panel(12:241,214.5,46,1e6,4e6),
       ssb = panel(254:483,430,289.5,2e4,6e4),
       catches = panel(496:725,681,518.5,1e4,3e4),
       fbar = panel(738:966,902.5,815,1,2))
}

black_sea_whiting <- function() {
  z <- gfcm_form("gfcm_whiting_black_sea","WHG_GSA_29","Black Sea",
                 2020,"update","XSA","run 2")
  years <- 1994:2020
  catch <- grep("^(19|20)[0-9]{2} [0-9]", z$lines(15:17),value = TRUE)
  # Table 11 wraps only the first age-0 weight onto a separate line.
  stopifnot(length(catch) == 54L, "0.004278" %in% z$lines(16))
  catch[28] <- sub("^1994 ", "1994 0.004278 ", catch[28])
  x <- as.matrix(read.table(text = catch))
  sop <- as.matrix(read.table(text = grep("^(19|20)[0-9]{2} ", z$lines(18), value = TRUE)))
  land <- grep("^(19|20)[0-9]{2} ", z$lines(10:11), value = TRUE)
  tonnes <- as.numeric(sub("^.* ","",land))
  stopifnot(all(as.integer(substr(land,1,4)) == 1980:2020),
            all(x[,1] == rep(years,2)), all(sop[,1] == years))
  # Table 13 wraps each final decimal digit below the 1994-2020 date range.
  lines <- z$lines(17)
  j <- grep("^1994- ",lines)
  M <- as.numeric(paste0(strsplit(lines[j]," ")[[1]][-1],strsplit(lines[j+2]," ")[[1]]))
  mat <- scan(text = sub("^1994-2020 ","",grep("^1994-2020 ",lines,value = TRUE)),quiet = TRUE)
  stopifnot(length(M) == 7L, length(mat) == 7L)
  inp <- z$matrix_input
  inputs <- rbind(
    inp(x[1:27,-1],years,0:6,"catch","Table 10",
        notes = "Landed numbers as printed. XSA excludes age 0. See source review before applying any SOP correction."),
    inp(x[28:54,-1],years,0:6,"catch_weight","Table 11"),
    z$input("catch","landings_biomass","biomass",1980:2020,NA,tonnes,"t","Table 6","Total",
            notes = "Annual landings as printed. Model catches show a 14-year discrepancy."),
    z$input("M","natural_mortality_at_age","per_year",NA,0:6,M,"yr-1","Table 13"),
    z$input("maturity","maturity_at_age","proportion",NA,0:6,mat,"proportion","Table 12"))
  fig <- whiting_panels(z$path)
  # Figure 17 confirms the discrepancy. Keep Table 6 landings and Table 10
  # numbers in their own years. Do not rescale either series.
  calc <- rowSums(x[1:27,-1] * x[28:54,-1]) / sop[,2]
  stopifnot(max(abs(calc - tonnes[1:27])) < 1, max(abs(fig$catches - calc)) < 100)
  output <- function(type,measure,value,unit,panel,age = NA,ages = "",precision) {
    z$output(type,measure,years[1:26],value[1:26],unit,paste("PDF p.30 Figure 17",panel),
             age,ages,source = "digitized",notes = paste("XSA run 2. Rounded to",precision))
  }
  out <- z$output
  outputs <- rbind(
    output("mortality","Fbar",round(fig$fbar,2),"yr-1","F",ages = "1-4",precision = "0.01 per year."),
    output("biomass","SSB",round(fig$ssb,-2),"t","SSB",precision = "100 t."),
    output("recruitment","recruitment",round(fig$recruits,-4),"thousand fish","Rec",age = 1,
           precision = "10000 thousand fish."),
    output("catch","catch_biomass",round(fig$catches,-2),"t","Catch",precision = "100 t. See year discrepancy in review."),
    out("mortality","Fbar",2020,1.37,"yr-1","Table 8-1",ages = "1-4"),
    out("biomass","SSB",2020,9802,"t","Table 8-1"),
    out("biomass","total_biomass",2020,20139,"t","Table 8-1"),
    out("recruitment","recruitment",2020,1189652,"thousand fish","Table 8-1",age = 1),
    out("catch","catch_biomass",2020,7947.7,"t","Table 8-1",notes = "Matches landings reported for 2006."))
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","Single GSA 29 stock, 1994-2020. Ages 1-6. Excludes age 0 and discards.","PDF p.14"),
    a("population","method","XSA run 2. rages 0, qages 3, fse 0.5, shrinkage 3 years and 3 ages.","Table 15"),
    a("catch","SOP","Annual factors in year order 1994 to 2020. See source review.",
      "Table 14"),
    a("index","tuning","Turkey commercial CPUE, Turkey East autumn, Bulgarian spring and Romanian spring and autumn surveys.","PDF p.20"),
    a("index","timing","unknown","PDF p.20 provides survey seasons only."),
    a("M","schedule","Fixed vector. Table 13 and methods cite ProdBiom. Adjacent text cites Gislason.","Table 13"),
    a("biology","stock_weight","Stock weights equal catch weights through 2015. Later stock weights not separately tabulated.","PDF p.14"),
    a("F","summary","Fbar ages 1-4.","Figure 17"))
  assumptions$notes[assumptions$setting == "SOP"] <- paste(sop[,2],collapse = ", ")
  gfcm_records(z,inputs,outputs,assumptions)
}
added <- black_sea_whiting()

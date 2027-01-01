source("data-raw/scripts/shared/gfcm_forms.R")

southern_alboran_sardine <- function() {
  z <- gfcm_form("gfcm_sardine_southern_alboran", "PIL_GSA_3", "Mediterranean Sea",
                 2019, "assessment", "a4a", NA_character_, reporting = 2020L)
  years <- 2008:2019
  ages <- 0:4
  stopifnot("Morocco" %in% z$lines(3),
            any(grepl("validated for quantitative advice",z$lines(1),fixed = TRUE)),
            any(grepl("SSBcurr=8831.1 tons",z$lines(18),fixed = TRUE)))
  annual <- function(p,n) {
    lines <- grep("^20[0-9]{2} ",z$lines(p),value = TRUE)
    x <- as.matrix(read.table(text = lines))
    stopifnot(ncol(x)==n+1, nrow(x)==length(years), all(x[,1]==years))
    x[,-1]
  }
  totals <- annual(8,3)
  x <- z$lines(13)
  header <- which(x == paste(c("age",years),collapse = " "))
  stopifnot(length(header)==1)
  catch <- as.matrix(read.table(text = x[header+seq_along(ages)]))
  stopifnot(all(catch[,1]==c("0","1","2","3","4+")))
  catch <- t(matrix(as.numeric(catch[,-1]),nrow=5))

  # Map printed cells to the nearest calendar-year header to keep internal blanks.
  p <- pdftools::pdf_data(z$path)[[14]]
  panel <- p[p$y > 121 & p$y < 207, ]
  labels <- panel[match(as.character(years), panel$text), ]
  stopifnot(!anyNA(labels$x), all(diff(labels$x)>30))
  grid <- matrix(NA_real_,nrow=length(years),ncol=4)
  for (i in 1:4) {
    left <- subset(panel, x < 95 & text == c("0","1","2","3+")[i])
    stopifnot(nrow(left)==1L)
    cells <- subset(panel, abs(y-left$y)<3 & x>95)
    j <- vapply(cells$x,function(x) which.min(abs(x-labels$x)),integer(1))
    stopifnot(!anyDuplicated(j), all(abs(cells$x-labels$x[j])<10),
              all(years[sort(j)]==c(2008,2012,2014,2015,2017:2019)), length(j)==7)
    grid[j,i] <- as.numeric(cells$text)
  }
  idx <- z$matrix_input(grid,years,0:3,"index","Section 6.1.4, PDF p. 14","ACOUMED",
                       unit = "thousand fish",season = "spring")
  idx$basis <- "numbers"
  idx$notes <- ifelse(is.na(idx$value),"Blank in spring survey table.",
                      "Abundance index at age from l2a. Age 3+.")
  params <- z$lines(14)
  h <- grep("^Age M .*Maturity",params)
  stopifnot(length(h)==1)
  rows <- grep("^[0-4][+]? [0-9.]+ [0-9.]+",params[(h+1):length(params)],value = TRUE)
  bio <- do.call(rbind,lapply(strsplit(rows," "),function(x) as.numeric(x[2:3])))
  stopifnot(nrow(bio)==5, all(bio[,1]==c(.87,.75,.61,.54,.50)))
  label <- "Section 6.1.4, set of parameters, PDF p. 14"
  inputs <- rbind(
    z$input("catch","landings_biomass","biomass",years,NA,totals[,1],"t","Table 3.1-3",
            fleet = "Total",notes = "Official landings. Same removals as the numbers at age."),
    z$matrix_input(catch,years,ages,"catch","Section 6.1.3, PDF p. 13",
                   notes = "Age 4+. Source converts catch length counts to age using l2a."),
    idx,
    z$input("M","natural_mortality_at_age","per_year",NA,ages,bio[,1],"yr-1",label),
    z$input("maturity","maturity_at_age","proportion",NA,ages,bio[,2],"proportion",label))
  y <- annual(15,5)
  o <- z$output
  label <- "Table 6.1.4-1, PDF p. 15, historical a4a"
  outputs <- rbind(
    o("mortality","Fbar",years,y[,1],"yr-1",label,ages = "0-3"),
    o("recruitment","recruitment",years,y[,2],"thousand fish",label,age = 0),
    o("biomass","total_biomass",years,y[,3],"t",label),
    o("biomass","SSB",years,y[,4],"t",label),
    o("catch","catch_biomass",years,y[,5],"t",label,notes = "Model estimate distinct from observed landings."))
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","Morocco, GSA 3. Annual a4a fit3, ages 0-4+. Validated quantitative advice.","Sections 2.1, 6.1 and 8"),
    a("catch","age_assignment","Moroccan landings 2008-2019, l2a from lengths. Weight matrix unavailable.","Sections 6.1.1-3"),
    a("index","timing","Spring only. Autumn excluded. Exact fraction unresolved.","Section 6.1.4","ACOUMED"),
    a("index","age_assignment","l2a from acoustic observations. Ages 0-3+, distinct from the catch plus group.","Section 6.1.4","ACOUMED"),
    a("biology","slicing","Linf=21, K=0.429, t0=-1.99 for catch and survey age slicing.","Section 6.1.4"),
    a("M","schedule","Gislason vector in the model parameter block, distinct from the 2019 biology summary.","Section 6.1.4 and Table 2-2.2"),
    a("F","process","Age smooth k=3 sharing ages 2+, plus year smooth k=7. Fbar ages 0-3.","Sections 6.1.1-2"),
    a("N","recruitment","Year smooth k=9.","Section 6.1.2"),
    a("q","form","Smooth by age with k=4.","Section 6.1.2","ACOUMED"))
  gfcm_records(z,inputs,outputs,assumptions)
}

added <- southern_alboran_sardine()

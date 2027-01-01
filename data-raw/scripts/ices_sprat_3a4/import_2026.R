source("data-raw/scripts/shared/ices_pelagic_updates.R")

sprat <- function() {
  r <- pelagic_run("ices_sprat_3a4", 2026, "spr.27.3a4", "Sprat",
    "ICES 3.a and 4", "Skagerrak, Kattegat and North Sea", "HAWG", "SMS",
    "smsR with TMB, two seasons", 2025, 1980, 2025, 0, "1-2", 21311, "32790321.v1",
    "51bd58e56d3d9623626b6b0a0a47028f095cc0e1")
  yr <- 1980:2025
  labels <- c("11.2.2","11.2.3","11.3.1","11.1.4","11.1.5","11.1.6",
              "11.1.7","11.1.8","11.1.9","11.1.10","11.1.11")
  panel <- function(i,n) r$panel(657:675, yr, n, paste("Table",labels[i]), paste("Table",labels[i+1]))
  input <- r$input
  output <- r$output
  note <- "July-June model year. Age 3 is 3+."
  y <- rep(yr, each = 8)
  ages <- rep(0:3, length(yr)*2)
  seasons <- rep(rep(c("S1","S2"),each = 4),length(yr))
  # The biological tables have no S1 age-0 column.
  b <- ages != 0 | seasons == "S2"
  biology <- function(i,type,measure,basis,unit) {
    input(type,measure,basis,y[b],ages[b],as.vector(t(panel(i,7))),unit,
      r$ref(labels[i]),season = seasons[b], notes = note,
      fleet = if (type == "catch_weight") "Total" else "")
  }
  x <- grep("^[12][0-9]{3} (IBTS_Q[13]|HERAS) ",r$lines(660:664),value=TRUE)
  idx <- read.table(text=x, na.strings="-")
  index <- do.call(rbind,lapply(1:4,function(i) {
    z <- idx[!is.na(idx[[i+2]]),]
    input("index","numbers_at_age","index_scale",z[[1]],i-1L,z[[i+2]],"native survey index",
      r$ref("11.3.1"),survey=z[[2]],season=ifelse(z[[2]]=="IBTS_Q1","S2","S1"),
      notes = paste(note,"IBTS scaled delta-GAM or combined HERAS. Multiplier unspecified."))
  }))
  stopifnot(nrow(index) == 318L)
  inputs <- rbind(
    input("catch","numbers_at_age","numbers",y,ages,as.vector(t(panel(1,8))),"thousand fish",
      r$ref("11.2.2"),"Total",season=seasons,notes=note),
    biology(2,"catch_weight","weight_at_age","g_per_fish","g/fish"),
    biology(4,"maturity","maturity_at_age","proportion","proportion"),
    biology(5,"M","natural_mortality_at_age","per_season","season-1"),index)
  annual <- panel(7,5)
  summary <- panel(10,5)
  output_n <- panel(9,8)
  stopifnot(all(summary[,1] == output_n[,1]), all(summary[,3] == r$series("StockSize")[1:46]),
            max(abs(annual[,5] - rowMeans(annual[,2:3]))) < 1e-6)
  outputs <- rbind(
    output("population","numbers_at_age",y,ages,as.vector(t(output_n)),"thousand fish",
           r$ref("11.1.9"),season = seasons,notes=note),
    output("mortality","fishing_mortality_at_age",y,ages,as.vector(t(panel(8,8))),
           "season-1",r$ref("11.1.8"),season=seasons,notes=note),
    output("mortality","fishing_mortality_at_age",rep(yr,each=4),rep(0:3,length(yr)),
           as.vector(t(annual[,1:4])),"yr-1",r$ref("11.1.7"),notes=note),
    r$estimate("Recruitment","recruitment","recruitment","thousand fish",0,notes=note),
    r$estimate("StockSize","biomass","SSB","t",notes=note),
    output("biomass","total_biomass",yr,NA,summary[,2],"t",r$ref("11.1.10"),notes=note),
    output("mortality","Fbar",yr,NA,annual[,5],"yr-1",paste(r$ref("11.1.7"),"and SAG 21311"),
           ages="1-2",low=head(r$series("Low_FishingPressure"),-1),
           high=head(r$series("High_FishingPressure"),-1),notes=paste(note,"90% limits.")))
  a <- r$assumption
  src <- "ICES HAWG 2026 section 11.6"
  taf <- "ICES TAF 2026 data.R"
  assumptions <- rbind(
    a("population","structure","July-June model years. S1 July-December. S2 January-June in the following year. Ages 0-3+.",src),
    a("recruitment","timing","1 July, age 0. IBTS Q1 in the following calendar year indexes age 0.",src),
    a("recruitment","relationship","Hockey stick with breakpoint 77157.",taf),
    a("F","pattern","Fully selected age 3. Blocks begin 1980 and 2015. Fbar ages 1-2.",taf),
    a("catch","likelihood","Catch SD break in 2006. End F in season 1 in the terminal year. Zero catch exclusions file absent.",taf),
    a("index","period","Ages 0-3+, season 2, start 0 end 0.5 within season.",taf,"IBTS_Q1"),
    a("index","period","Ages 1-3+, season 1, start 0.17 end 0.33 within season.",taf,"IBTS_Q3"),
    a("index","period","Ages 1-2, season 1, start 0 end 0.17 within season.",taf,"HERAS"),
    a("M","schedule","Fixed external multispecies estimates by season, year and age. Recent estimates smoothed over three years.",src),
    a("biology","weight","Stock weights equal catch weights. S1 weights used for SSB at 1 July.",src),
    a("biology","maturity","Fixed ogive for ages 0-3+ is 0, 0.4, 0.9, 1.", "HAWG 2026 section 11.4"),
    a("likelihood","weighting","359 catch, 318 survey and 46 stock-recruit observations. Component weights all one.",r$ref("11.1.6")))
  c(r[c("stocks","assessments")],list(assumptions=assumptions,inputs=inputs,outputs=outputs))
}
added <- pelagic_records(sprat())

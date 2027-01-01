source("data-raw/scripts/shared/ices_pelagic_updates.R")

iberian_sardine <- function() {
  r <- pelagic_run("ices_iberian_sardine_8c9a", 2026, "pil.27.8c9a", "Sardine",
    "ICES 8.c and 9.a", "Cantabrian Sea and Atlantic Iberian waters",
    "WGHANSA", "Stock Synthesis", "SS3", NA_integer_, 1978, 2026, 0, "2-5", 26045,
    "32614524.v3", "3400977e1d9e2871bcf442a6cfec89875cfcfb3a")
  input <- r$input
  output <- r$output
  a <- r$assumption
  yr <- 1978:2025
  years <- 1978:2026
  yy <- rep(yr,each=7)
  y <- rep(years,each=7)
  age <- rep(0:6,length(yr))
  ages <- rep(0:6,length(years))
  tab <- r$panel
  catches <- tab(294:295,yr,7)
  wc <- tab(303:304,1990:2025,7)
  ws <- tab(305:306,years,7)
  # Table 7.3.4.1 reports a single fixed 1978-1990 schedule, under 1990.
  wc <- wc[match(pmax(yr,1990),1990:2025),]
  m <- as.numeric(sub("^Age [0-6] ","",grep("^Age [0-6] ",r$lines(272), value=TRUE)))
  mature <- read.table(text = sub(" DEPM[0-9]+$","",r$lines(638)[3:6]))
  stopifnot(length(m)==7L, identical(mature[[1]],2023:2026))
  # The subarea survey tables have conflicting captions. The abundance rows
  # and the assessment description use thousands. Preserve the two components.
  spring <- function(page,survey,region,ages,ref) {
    line <- tail(grep("^Abundance ",r$lines(page), value=TRUE),1)
    n <- scan(text = sub("^.*[)] ","",line),quiet=TRUE)
    stopifnot(length(n)==length(ages)+1L,abs(sum(head(n,-1))-tail(n,1))<=2)
    input("index","numbers_at_age","numbers",2026,ages,head(n,-1),"thousand fish",
      r$ref(ref),survey=survey,region=region,notes="Spring survey component before combining and applying the model age grid.")
  }
  inputs <- rbind(
    input("catch","numbers_at_age","numbers",yy,age,as.vector(t(catches)),"thousand fish",
      r$ref("7.2.4.3"),"Total",sample_size=ifelse(yy<=1990,50,75),
      notes="Raised numbers underlying fishery compositions. Age 6+."),
    input("catch","catch_biomass","biomass",years,NA,r$series("Catches"),"t",r$sag,"Total",
      notes=ifelse(years==2026,"Assumed 2026 catch under member state agreement.","Assessment catch."),
      source="official_machine_readable"),
    input("catch_weight","weight_at_age","kg_per_fish",yy,age,as.vector(t(wc)),"kg/fish",
      r$ref("7.3.4.1"),"Total",notes="1978-1990 fixed schedule. Age 6+."),
    input("weight","weight_at_age","kg_per_fish",y,ages,as.vector(t(ws)),"kg/fish",
      r$ref("7.3.4.2"),notes="Age 0 stock weight zero. Age 6+."),
    input("M","natural_mortality_at_age","per_year",NA,0:6,m,"yr-1",
      "WGHANSA 2026 sections 7.3.6 and 7.4.1"),
    input("maturity","maturity_at_age","proportion",rep(2023:2026,each=6),rep(1:6,4),
      as.vector(t(mature[,-1])),"proportion","WGHANSA 2026 PDF p.638 stock maturity table",
      notes="DEPM schedule for ages 1-6+. Final SS3 fecundity file unavailable."),
    input("maturity","maturity_at_age","proportion",NA,0,0,"proportion",
      "ICES TAF 2026 data.R maturity[,2]",source="native_model"),
    spring(300,"PELAGO","Portugal and Gulf of Cadiz",0:8,"7.3.2.1.1"),
    spring(301,"PELACUS","North and northwest Spain",1:8,"7.3.2.2.1"),
    input("index","numbers_at_age","numbers",2026,0,885980,"thousand fish",
          r$ref("7.3.3.1"),survey="IBERAS",region="9.a Central-North"),
    input("index","spawning_output_index","biomass",2026,NA,386452,"t",
          r$ref("7.3.1"),survey="DEPM",notes="Reported survey CV 28%. Assessment input CV 25%."))
  F <- tab(310:311,yr,8)
  N <- tab(312:313,years,7)
  # The first two numeric columns are recruitment and its CV. Verify the
  # ordering using age-0 numbers, SAG biomass and landings.
  totals <- tab(314:315,years,9)
  stopifnot(all(totals[,1]==N[,1]), all(totals[,3]==r$series("StockSize")),
            all(totals[,9]==r$series("Catches")))
  outputs <- rbind(
    output("population","numbers_at_age",y,ages,as.vector(t(N)),"thousand fish",r$ref("7.4.1.3"),
           notes="Start of year. Age 6+."),
    output("mortality","fishing_mortality_at_age",yy,age,as.vector(t(F[,-1])),"yr-1",r$ref("7.4.1.2"),
           notes="Age 6+."),
    r$estimate("Recruitment","recruitment","recruitment","thousand fish",0),
    r$estimate("StockSize","biomass","biomass_at_age","t",ages="1+",notes="Biomass aged 1+."),
    output("biomass","SSB",years,NA,totals[,4],"t",r$ref("7.4.1.4"),
           notes=paste("Reported CV",totals[,5])),
    r$estimate("FishingPressure","mortality","Fbar","yr-1",ages="2-5",
               notes=ifelse(years==2026,"Based on assumed 2026 catch.","")))
  src <- "ICES WGHANSA 2026 section 7.4.1"
  assumptions <- rbind(
    a("population","structure","Annual SS3, 1978-2026. Ages 0-6+. Assumed catch in 2026 and observed age compositions through 2025.",src),
    a("recruitment","relationship","Beverton-Holt. Input steepness 0.71 and lognormal deviations penalized with sigma 0.74.",src),
    a("N","initialization","Initial equilibrium catch 135000 t, early deviations and 1972 equilibrium.",src),
    a("F","selectivity","Estimated age random walk relative to age 0. Ages 4-5 share age 3. Periods 1978-1987, 1988-2005 and 2006 onward.",src),
    a("catch","likelihood","Catch total and age composition. Input sample sizes 50 to 1990 then 75. Components equally weighted.",src),
    a("index","spring","Joint spring acoustic total and ages from 1996. Equal selectivity, input age sample size 25.",src),
    a("q","surveys","Spring acoustic and DEPM simple catchability with extra error, input CV 25%. Autumn age-0 survey power model.",src),
    a("index","timing","unknown","2026 spring PELAGO and PELACUS, autumn juvenile and DEPM surveys. Exact model fractions unavailable."),
    a("M","schedule","Fixed by age.",src),
    a("biology","stock","DEPM stock weights and maturity interpolated by the assessment and fixed through 1998. Age 0 stock weight zero.",src))
  c(r[c("stocks","assessments")],list(assumptions=assumptions,inputs=inputs,outputs=outputs))
}
added <- pelagic_records(iberian_sardine())

source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
series <- function(id) {
  x <- read("inputs",id,"assessment_id")
  y <- read("outputs",id,"assessment_id")
  a <- read("assessments",id,"assessment_id")
  stopifnot(nrow(a)==1, a$model_family=="a4a", a$assessment_year==2021, a$terminal_year==2019)
  alboran <- grepl("alboran",id)
  first <- if (alboran) 2003 else 2004
  ages <- if (alboran) 0:5 else 0:4
  grid <- function(m, first = first_year, bins = ages) {
    years <- first:2019
    m <- m[order(m$year,m$age),]
    stopifnot(nrow(m)==length(years)*length(bins), all(m$year==rep(years,each=length(bins))))
    if (!is.na(bins[1])) stopifnot(all(m$age==rep(bins,length(years))))
    matrix(m$value,ncol=length(bins),byrow=TRUE)
  }
  first_year <- first
  catch <- grid(subset(x,type=="catch"))
  n <- grid(subset(y,measure=="numbers_at_age"))
  f <- grid(subset(y,measure=="fishing_mortality_at_age"))
  s <- grid(subset(y,measure=="mature_biomass_at_age"))
  fbar <- grid(subset(y,measure=="Fbar"),bins=NA)[,1]
  biomass <- grid(subset(y,measure=="total_biomass"),bins=NA)[,1]
  ssb <- grid(subset(y,measure=="SSB"),bins=NA)[,1]
  idx <- subset(x,type=="index")
  stopifnot(all(idx$survey=="MEDIAS"),all(idx$season=="summer"),
            all(abs(rowSums(s)-ssb)<=2),all(x$unit[x$type=="catch"]=="thousand fish"))
  if (alboran) {
    wt <- grid(subset(x,type=="weight"))
    survey <- grid(idx,2013,1:5)
    stopifnot(catch[1,1]==260370,catch[17,6]==85,wt[17,1]==.022,
              all(wt==grid(subset(x,type=="catch_weight"))),
              all(abs(rowSums(n*wt)-biomass)<.56),
              all(abs(sweep(n*wt,2,c(.34,.91,1,1,1,1),"*")-s)<.56),
              all(abs(rowMeans(f[,2:5])-fbar)<.001),all(rowMeans(f[,1:4])<fbar),
              n[17,1]==219262,ssb[17]==4525, f[17,6]==8.232, fbar[17]==1.821,
              survey[1,1]==28342,sum(survey==0)==3,
              all(x$value[x$type=="M"]==c(.87,.75,.61,.54,.5,.48)))
  } else {
    survey <- grid(idx,2009,0:3)
    stopifnot(catch[1,1]==272491,catch[16,5]==0,all(n[,5]>0),
              !any(x$type %in% c("weight","catch_weight")), all(x$value[x$type=="M"]==.7),
              all(x$value[x$type=="maturity"]==c(.65,.97,.99,1,1)),
              all(abs(rowMeans(f[,1:3])-fbar)<.001),
              survey[1,1]==3622845,survey[11,4]==13660,
              ssb[16]==9700, n[16,1]==386930, fbar[16]==1.192)
  }
}
series("gfcm_sardine_northern_alboran_2021")
series("gfcm_sardine_northern_spain_2021")

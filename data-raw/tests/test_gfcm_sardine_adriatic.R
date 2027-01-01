source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "gfcm_sardine_adriatic_2021"
a <- read("assessments",id,"assessment_id")
x <- read("inputs",id,"assessment_id")
y <- read("outputs",id,"assessment_id")
stopifnot(nrow(a)==1L, a$model_family=="a4a", a$assessment_year==2021, a$terminal_year==2019)
grid <- function(m, years, ages) {
  m <- m[order(m$year, m$age),]
  stopifnot(nrow(m) == length(years)*length(ages),
            all(m$year == rep(years,each = length(ages))),
            all(m$age == rep(ages,length(years))))
  matrix(m$value,ncol=length(ages), byrow=TRUE)
}
cw <- subset(x,type=="catch_weight")
catch <- subset(x,type=="catch")
caa <- grid(catch, 2000:2019, 0:4)
w <- grid(cw, 2000:2019, 0:4)
sop <- rowSums(caa*w)
stopifnot(all(catch$unit=="thousand fish"), caa[1,1] == 62898.89, caa[20,5] == 12790.14,
          all(cw$source_type=="digitized"), all(cw$unit=="kg/fish"),
          all(w==grid(subset(x,type=="weight"),2000:2019,0:4)),
          abs(w[1,5]-.0436)<.0002, abs(w[9,1]-.0162)<.0002, abs(w[20,5]-.0361)<.0002,
          which.max(sop)==15, abs(sop[20]-64960.7)<400,
          all(x$value[x$type=="M"]==c(1.06,.83,.69,.61,.48)),
          all(x$value[x$type=="maturity"]==c(0,1,1,1,1)))
echo <- function(s,years) grid(subset(x,survey==s),years,0:4)
stopifnot(echo("Echo West 17",2004:2014)[1,1]==34721.08,
          echo("Echo West 18",2004:2014)[1,1]==443299.667,
          echo("Echo East",2013:2019)[7,2]==466681.9248,
          echo("Echo L",2015:2019)[5,5]==0,
          sum(x$notes=="Retained in final a4a.",na.rm=TRUE)==136,
          nrow(subset(x,survey=="PELMON" & is.na(age)))==8)
est <- function(k) {
  m <- subset(y,measure==k)
  stopifnot(nrow(m)==20,all(sort(m$year)==2000:2019))
  m$value[order(m$year)]
}
ssb <- est("SSB")
f <- est("Fbar")
stopifnot(sum(y$source_type=="digitized")==79,
          all(is.na(y$lwr)),all(is.na(y$upr)),
          abs(ssb[1]-180000)<5000,which.max(ssb)==4,ssb[20]==198600,
          which.max(est("catch_biomass"))==15,
          which.max(est("recruitment"))==19,
          abs(f[1]-.3)<.04, abs(f[20]-.47*4.43)<.04)

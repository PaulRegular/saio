source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
id <- "gfcm_sardine_southern_alboran_2020"
a <- read("assessments",id,"assessment_id")
x <- read("inputs",id,"assessment_id")
y <- read("outputs",id,"assessment_id")
stopifnot(nrow(a)==1, a$model_family=="a4a",a$assessment_year==2020,a$terminal_year==2019,
          grepl("PIL_GSA_3_2019_MAR.pdf",a$assessment_url,fixed=TRUE),
          !any(x$type %in% c("weight","catch_weight")))
catch <- subset(x,type=="catch" & measure=="numbers_at_age")
land <- subset(x,measure=="landings_biomass")
survey <- subset(x,type=="index")
stopifnot(nrow(catch)==60,nrow(land)==12,nrow(survey)==48,all(catch$unit=="thousand fish"),
          all(table(catch$year,catch$age)==1),all(sort(unique(catch$age))==0:4),
          with(catch,value[age==0 & year==2008])==17595,
          with(catch,value[age==4 & year==2019])==361,
          all(land$unit=="t"),land$value[land$year==2019]==4441,
          all(survey$season=="spring"),all(survey$survey=="ACOUMED"),
          all(survey$unit=="thousand fish"),all(sort(unique(survey$age))==0:3),
          all(table(survey$year,survey$age)==1),
          all(is.na(survey$value)==(survey$year %in% c(2009:2011,2013,2016))),
          with(survey,value[age==1 & year==2014])==4069279,
          with(survey,value[age==0 & year==2015])==1905315,
          with(survey,value[age==3 & year==2019])==0,
          sum(survey$value==0,na.rm=TRUE)==1,
          all(x$value[x$type=="M"]==c(.87,.75,.61,.54,.50)),
          all(x$value[x$type=="maturity"]==c(.34,.91,1,1,1)))
v <- function(quantity) {
  s <- subset(y,measure==quantity)
  stopifnot(nrow(s)==12, all(sort(s$year)==2008:2019))
  s$value[order(s$year)]
}
stopifnot(nrow(y)==60,all(y$age_group[y$measure=="Fbar"]=="0-3"),
          all(y$age[y$measure=="recruitment"]==0),
          all(y$source_type=="official_table"),all(is.na(y$se)),
          all(v("SSB")<v("total_biomass")),
          v("SSB")[12]==8831.086, v("catch_biomass")[12]==4634.256,
          v("Fbar")[12]==1.100088,v("recruitment")[12]==397878.9)

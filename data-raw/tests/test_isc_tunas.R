source("data-raw/scripts/shared/read_curation_database.R")
read <- .saio_local_tables("database")$read
ids <- c("north_pacific_albacore_2026", "noaa_isc_pacific_bluefin_2024")
events <- read("assessments", ids, "assessment_id")
inputs <- read("inputs", ids, "assessment_id")
outputs <- read("outputs", ids, "assessment_id")
reg <- read.csv(file.path("database", "candidates.csv"))
units <- c("NOAA:11682", "DFO:Pacific:Albacore Tuna - North Pacific", "NOAA:11687")
rows <- reg[match(units, reg$candidate_id),]
stopifnot(all(rows$eligibility == "eligible"), all(rows$import_status == "partial"),
          all(rows$match_status == "matched"), all(rows$matched_stock_id == rows$candidate_unit_id),
          length(unique(rows$matched_stock_id)) == 2L,
          nrow(events) == 2L, all(events$inputs_status == "partial"),
          all(events$terminal_year[match(ids,events$assessment_id)] == c(2024,2022)),
          all(events$model_version[match(ids,events$assessment_id)] == c("3.30.24","3.30.22")))
check <- function(x, metric, year, value, column = "value") {
  i <- x$measure %in% metric & x$year %in% year
  stopifnot(sum(i) == length(value), isTRUE(all.equal(as.numeric(x[[column]][i]), value)))
}

x <- subset(inputs,assessment_id == ids[1])
b <- subset(outputs,assessment_id == ids[1])
stopifnot(nrow(x) == 104, nrow(b) == 158, sum(x$survey == "F10",na.rm=TRUE)==58,
          all(subset(x,type=="index")$season=="Q2"))
check(subset(x,sex=="female" & age==3), "natural_mortality_at_age", NA, .48)
check(subset(x,sex=="male" & age==15), "natural_mortality_at_age", NA, .39)
check(subset(x,age==5), "maturity_at_age", NA, .5)
check(x,"catch_biomass",2024,42402)
check(x,"relative_abundance_index",1996,9.010)
check(x,"abundance_index_cv",2024,.013)
check(b,"SSB",2024,84209)
check(b,"total_biomass",2024,924157)
check(b,"recruitment",2022,314422)
check(b,"recruitment",2022,93000,"lwr")
check(b,"recruitment",2022,536000,"upr")
check(b,"SSB_ratio_to_unfished",2024,.83,"upr")
check(b,"fishing_intensity_percent_SPR",2024,72)

x <- subset(inputs,assessment_id == ids[2])
b <- subset(outputs,assessment_id == ids[2])
cc <- subset(x,type=="catch")
stopifnot(nrow(x)==2088,nrow(b)==200,nrow(cc)==1832,
          all(table(cc$fleet)>0),length(unique(cc$fleet))==26,
          all(cc$year_basis=="model_year"),!anyDuplicated(cc[c("fleet","year","season")]),
          all(cc$unit[cc$basis=="numbers"]=="thousand fish"),
          all(cc$unit[cc$basis=="biomass"]=="tonnes"),
          max(subset(x,survey=="S3")$year)==2010, max(subset(x,survey=="S1")$year)==2019)
check(subset(x,age==20),"weight_at_age",NA,314.7)
check(subset(x,age==3),"maturity_at_age",NA,.2)
check(subset(x,age==1),"natural_mortality_at_age",NA,.386)
check(subset(x,fleet=="F1"&season=="Q1"),"catch_biomass",1983,8)
check(subset(x,fleet=="F6"&season=="Q1"),"catch_biomass",2022,1306)
check(subset(x,fleet=="F22"&season=="Q1"),"catch_numbers",2022,25.7)
check(subset(x,fleet=="F25"&season=="Q1"),"discard_numbers",2022,135.9)
check(subset(x,survey=="S3"),"relative_abundance_index",1983,.91)
check(subset(x,survey=="S5"),"relative_abundance_index",2022,2.47)
check(b,"SSB",1983,15429)
check(b,"SSB",2022,144483)
check(b,"recruitment",2022,11467)
check(b,"SSB_ratio_to_unfished",2022,23.2)

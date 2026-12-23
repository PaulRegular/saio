source("data-raw/scripts/shared/read_curation_database.R")
id <- "dfo_pop_bc_2023"
x <- read_assessment(id, read_database(database_dir = "database", assessment_id = id))
i <- x$inputs;o <- x$outputs
stopifnot(is.na(x$stocks$charbonneau_id),x$stocks$ocean=="Northeast Pacific",
  x$assessment$assessment_year==2023,x$assessment$estimate_terminal_year==2024,
  setequal(i$region[i$measure=="total_biomass"],c("5ABC","3CD","5DE")),
  length(unique(i$fleet[!is.na(i$fleet)]))==3,length(unique(i$survey[!is.na(i$survey)]))==6,
  setequal(i$sex[i$measure=="proportion_at_age"],c("female","male")),
  all(i$age_error[i$measure=="proportion_at_age"]>=0),
  all(abs(i$sampling_time[i$type=="index" & i$measure=="total_biomass"]-5/12)<1e-12),
  !any(i$type=="M"),!any(o$measure=="numbers_at_age"),!any(o$measure=="fishing_mortality_at_age"))
w <- i[i$type=="weight",]
stopifnot(nrow(w)==4*61,all(is.na(w$year)),all(w$value>0),
  all(w$source_type=="reconstructed_source_input"),setequal(w$season,c("begin_year","mid_year")),
  w$value[w$sex=="female" & w$season=="begin_year" & w$age==10]==.692217,
  w$value[w$sex=="male" & w$season=="mid_year" & w$age==60]==.976575)
ssb <- o[o$measure=="SSB" & o$year==2024,]
stopifnot(nrow(ssb)==4,all(ssb$year==2024),all(is.na(ssb$se)),
  ssb$value[ssb$region=="BC coast"]==61965,
  ssb$lwr[ssb$region=="BC coast"]==44390,ssb$upr[ssb$region=="BC coast"]==90825,
  all(grepl("90%",ssb$notes,fixed=TRUE)))
m <- o[o$measure=="natural_mortality_at_age",]
stopifnot(nrow(m)==2*89*61,all(m$value[m$sex=="female"]==.05229),
  all(m$value[m$sex=="male"]==.05939),all(m$lwr[m$sex=="female"]==.04365),
  all(grepl("90%",m$notes,fixed=TRUE)),
  any(grepl("fixed .9",x$assumptions$value,fixed=TRUE)))

# Compare the historical records to independent readings of the coastwide
# panels in Figures 5 and 6, pp. 20-21, and numerical statements on p. 226.
b <- subset(o, measure == "SSB" & year < 2024)
r <- subset(o, measure == "recruitment")
stopifnot(nrow(b) == 89L, setequal(b$year, 1935:2023), all(b$unit == "t"),
  all(b$sex == "female"), b$value[b$year == 1935] == 106053,
  nrow(r) == 85L, setequal(r$year, setdiff(1935:2023, 1972:1975)),
  all(r$sex == "combined"), all(r$age == 0), all(r$unit == "thousand fish"),
  r$value[r$year == 1952] == 401000, all(grepl("Figure F.30", b$source_reference, fixed=TRUE)),
  all(grepl("Figure F.31", r$source_reference, fixed=TRUE)))
years <- c(1935, 1952, 1965, 1976, 2006, 2023)
stopifnot(all(abs(b$value[match(years,b$year)] / 1000 - c(106,98,169,72,43,63)) < 1),
          all(abs(r$value[match(years,r$year)] / 1000 - c(11,401,19,116,81,11)) < 1))
h <- rbind(b, r)
mixed <- (h$measure == "SSB" & h$year == 1935) | (h$measure == "recruitment" & h$year == 1952)
stopifnot(all(h$region == "BC coast"), all(is.na(h$se)),
          all(0 < h$lwr & h$lwr < h$value & h$value < h$upr),
          all(grepl("90%", h$notes, fixed=TRUE)),
          all(h$source_type[mixed] == "official_document"),
          all(startsWith(h$notes[mixed], "Digitized fields: lwr, upr.")),
          all(h$source_type[!mixed] == "digitized"))

source("data-raw/scripts/dfo_pop_bc/bc_pop_historical_outputs.R")
expected <- bc_pop_historical_outputs()
pos <- match(paste(h$measure,h$year), paste(expected$measure,expected$year))
for (field in c("lwr","value","upr","source_type","source_reference","notes"))
  stopifnot(all(h[[field]] == expected[[field]][pos]))
cat("BC POP inputs, fixed weights, M, historical figure readings and 2024 boundary summaries passed.\n")

source("data-raw/scripts/shared/gfcm_forms.R")
source("data-raw/scripts/shared/gfcm_spanish_sardine.R")

northern_spain_sardine <- function() {
  z <- gfcm_form("gfcm_sardine_northern_spain", "PIL_GSA_6", "Mediterranean Sea",
                 2019, "assessment", "a4a", "FLa4a 1.1.2, FLCore 2.6.4")
  years <- 2004:2019
  ages <- 0:4
  panel <- function(p,start = 1) sardine_panel(z,p,years,5,start)
  page18 <- z$lines(18)
  stopifnot(any(grepl("Natural mortality is 0.7",page18,fixed = TRUE)),
            any(grepl("0.65, 0.97, 0.99, 1, 1",page18,fixed = TRUE)))
  idx <- z$matrix_input(sardine_panel(z,22,2009:2019,4),2009:2019,0:3,"index","Table 6.1.1.2",
    "MEDIAS",unit = "thousand fish",season = "summer",notes = "Age 3+. Survey plus group differs from catch.")
  idx$basis <- "numbers"
  inputs <- rbind(
    z$matrix_input(panel(20:21),years,ages,"catch","Table 6.1.1.1",notes = "Age 4+."),
    idx,
    z$input("M","natural_mortality_at_age","per_year",NA,ages,.7,"yr-1","Input parameters, PDF p. 18",
            transformation = "Repeat stated scalar over fitted ages."),
    z$input("maturity","maturity_at_age","proportion",NA,ages,c(.65,.97,.99,1,1),"proportion","Input parameters, PDF p. 18"))
  outputs <- sardine_estimates(z,years,panel(22),panel(23,12),panel(22:23,17),panel(24),
    c("Table 6.1.1.3","Table 6.1.1.5","Table 6.1.1.4","Table 6.1.1.6"),0:2,
    "Arithmetic ages 0-2, verified from printed F.")
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","Main a4a ages 0-4+. No 2010 break.","PDF pp. 18 and 28"),
    a("catch","source","Annual age-length keys, 2004-2019.","PDF p. 18"),
    a("index","timing","Summer MEDIAS. 29 June to 18 July reported. Exact offset unresolved.","PDF p. 12","MEDIAS"),
    a("index","coverage","2009-2019, ages 0-3+. Use tabulated numbers in thousands.","PDF pp. 18, 21-22","MEDIAS"),
    a("F","grouping","Fbar ages 0-2. Estimated F identical across ages 2-4+ to printed precision.","Tables 6.1.1.3 and 6.1.1.6"),
    a("M","schedule","Fixed scalar 0.7 per year.","PDF pp. 18 and 28"))
  gfcm_records(z,inputs,outputs,assumptions)
}

added <- northern_spain_sardine()

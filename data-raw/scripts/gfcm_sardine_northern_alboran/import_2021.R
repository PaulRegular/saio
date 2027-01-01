source("data-raw/scripts/shared/gfcm_forms.R")
source("data-raw/scripts/shared/gfcm_spanish_sardine.R")

alboran_sardine <- function() {
  z <- gfcm_form("gfcm_sardine_northern_alboran", "PIL_GSA_1", "Mediterranean Sea",
                 2019, "assessment", "a4a", "FLa4a 1.1.2, FLCore 2.6.4")
  years <- 2003:2019
  ages <- 0:5
  panel <- function(page,start = 1) sardine_panel(z,page,years,6,start)
  W <- panel(21)
  N <- panel(25,18)
  S <- panel(25)
  annual <- sardine_panel(z,29,years,5)
  page19 <- z$lines(19)
  M <- c(0.87, 0.75, 0.61, 0.54, 0.50, 0.48)
  mat <- c(0.34, 0.91, 1, 1, 1, 1)
  stopifnot(any(grepl("0.87, 0.75, 0.61, 0.54, 0.50, 0.48",page19,fixed = TRUE)),
            any(grepl("0.34, 0.91, 1, 1, 1, 1",page19,fixed = TRUE)),
            all(abs(sweep(N*W,2,mat,"*") - S) < .56), all(abs(rowSums(N*W) - annual[,3]) < .56))
  cw <- z$matrix_input(W,years,ages,"catch_weight","Table 6.1.1-2",
    notes = "kg/fish verified against stock numbers, mature biomass at age and total biomass.")
  sw <- cw
  sw$type <- "weight"
  sw$fleet <- ""
  sw$source_type <- "reconstructed_source_input"
  sw$transformation <- "Use printed catch weights as stock weights, verified against all 102 SSB cells and 17 total biomasses."
  inputs <- rbind(
    z$matrix_input(panel(20),years,ages,"catch","Table 6.1.1-1",
      notes = "Age 5+. Scale in thousands consistent with Figure 6.1.1 and kg weights."),
    cw, sw,
    z$matrix_input(sardine_panel(z,22,2013:2019,5),2013:2019,1:5,"index","Table 6.1.1-3",
      "MEDIAS",season = "summer",notes = "Age 5+. Printed zeros retained. No age 0 in fitted index."),
    z$input("M","natural_mortality_at_age","per_year",NA,ages,M,"yr-1","Input parameters, PDF p. 19"),
    z$input("maturity","maturity_at_age","proportion",NA,ages,mat,"proportion","Input parameters, PDF p. 19"))
  outputs <- sardine_estimates(z,years,panel(24),N,S,annual,
    c("Table 6.1.1-4","Table 6.1.1-6, PDF p. 25","Table 6.1.1-5","Table 6.1.1-6, PDF p. 29"),
    1:4,"Printed 0-3 label conflicts with all annual means, which match ages 1-4.")
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","Annual main a4a, ages 0-5+. Precautionary advice.","PDF pp. 18-19, 24"),
    a("catch","source","Annual age-length keys, 2003-2019.","PDF pp. 19-20"),
    a("index","timing","MEDIAS June-July. Exact offset unresolved.","Table 4.1-1","MEDIAS"),
    a("index","weighting","Ages 1-5+ downweighted by 50 percent per text. Code sets index.var to 0.5. Age 0 removed.","PDF p. 24","MEDIAS"),
    a("q","form","MEDIAS smooth by age with k=4.","PDF p. 24","MEDIAS"),
    a("F","process","Additive age and year smooths with k=3 and 4. Fbar verified ages 1-4.","PDF pp. 24 and 29"),
    a("N","recruitment","Year smooth with k=8.","PDF p. 24"),
    a("M","schedule","Fixed Gislason by age.","PDF p. 19"))
  gfcm_records(z,inputs,outputs,assumptions)
}

added <- alboran_sardine()

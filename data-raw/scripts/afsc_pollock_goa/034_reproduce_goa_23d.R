# Reproduce Model 23d in an empty scratch directory. Requires Rtools on
# Windows. Call goa_reproduce_23d() before goa_reproduced_surfaces().
# Source files stay unchanged and the saved production fit remains unavailable.
goa_reproduce_23d <- function(root = ".") {
  id <- "afsc_pollock_goa_2024"
  cache <- normalizePath(file.path(root,"source_cache/afsc_pollock_goa",id))
  manifest <- read.csv(file.path(root,"data-raw/provenance",id,"sources.csv"),
                       colClasses = "character")
  files <- c("R_tmb_fns.R","data_2024_goa_pk.cpp","data_2024_pk24_12.txt",
             "data_2024_run_assessment.R")
  for (f in files) {
    path <- file.path(cache, f)
    raw <- readBin(path, "raw", n = file.size(path))
    sha <- digest::digest(raw, algo = "sha256", serialize = FALSE)
    stopifnot(identical(sha, tolower(manifest$sha256[match(f,manifest$file)])))
  }
  scratch <- tempfile("goa23d_")
  stopifnot(dir.create(scratch))
  old <- setwd(scratch)
  on.exit(setwd(old), add = TRUE)
  api <- new.env(parent = environment())
  sys.source(file.path(cache,"R_tmb_fns.R"),envir = api)
  # Reproduce the transformations in the 2024 run_assessment.R script.
  input <- api$prepare_pk_input(cache, "data_2024_pk24_12.txt",
                                version = "23d: 2024 final", complike = "D-M")
  input$map$log_q4 <- input$map$log_q5 <- factor(NA)
  input$dat$multN_srv1 <- input$dat$multN_srv1*2
  input$dat$multN_srv3 <- input$dat$multN_srv3*2
  input$dat$multN_srv6 <- input$dat$multN_srv6*2
  stopifnot(input$dat$check == -999, identical(input$random,"Ecov_exp"),
            input$dat$complike == 2, input$dat$styr == 1970, input$dat$endyr == 2024)
  stopifnot(file.copy(file.path(cache,"data_2024_goa_pk.cpp"),"goa_pk.cpp"))
  TMB::compile("goa_pk.cpp", flags = "-O1 -g0")
  dll <- normalizePath(TMB::dynlib("goa_pk"))
  dyn.load(dll)
  obj <- TMB::MakeADFun(data = input$dat, parameters = input$pars, map = input$map,
                        random = input$random, DLL = input$modfile, silent = TRUE)
  # fit_pk() uses TMBhelper to call nlminb with these default limits and
  # one Newton step. Use the same sequence explicitly. No parameter changes.
  opt <- nlminb(obj$par,obj$fn,obj$gr,control = list(eval.max = 10000,iter.max = 10000))
  stopifnot(opt$convergence == 0)
  gradient <- obj$gr(opt$par)
  p <- opt$par - solve(optimHess(opt$par, obj$fn, obj$gr), gradient)
  objective <- obj$fn(p)
  max_gradient <- max(abs(obj$gr(p)))
  stopifnot(abs(objective - 1345.795) < .001, max_gradient < 1e-5)
  report <- obj$report()
  TMB::FreeADFun(obj)
  dyn.unload(dll)
  report
}

goa_reproduced_surfaces <- function(report, outputs) {
  id <- "afsc_pollock_goa_2024"
  x <- subset(outputs, assessment_id == id)
  years <- 1970:2024
  ages <- 1:10
  stopifnot(all(report$years == years), all(report$ages == ages),
            identical(dim(report$N),c(55L,10L)), identical(dim(report$slctfsh), c(55L,10L)),
            length(report$F) == 55L, all(report$slctfsh[,7] == 1))
  # 1 billion fish at 1 kg per fish is 1 million tonnes. The report
  # prints millions of fish and thousands of tonnes, respectively.
  check <- function(what, estimate, unit) {
    v <- subset(x, measure == what)
    v <- v[order(v$year,v$age),]
    stopifnot(length(estimate) == nrow(v), all(v$unit == unit),
              max(abs(as.vector(estimate)*1000 - v$value)) <= .5)
  }
  check("numbers_at_age",t(report$N), "million fish")
  check("recruitment",report$recruit, "million fish")
  check("SSB",report$Espawnbio, "thousand t")
  check("total_biomass",report$Esumbio[8:55], "thousand t")
  F <- sweep(report$slctfsh, 1L, report$F, "*")
  stopifnot(all(is.finite(F)), all(F>0), all(report$N>0))
  row <- function(type, measure, unit, values, note, fleet = NA_character_) {
    data.frame(assessment_id = id, type = type, measure = measure, fleet = fleet,
               survey = NA_character_, sex = NA_character_, region = NA_character_,
               season = NA_character_, year = rep(years, each = 10),age = rep(ages, 55),
               age_group = rep(c(rep(NA_character_,9),"10+"),55),
               value = as.vector(t(values)), se = NA_real_, lwr = NA_real_, upr = NA_real_,
               unit = unit, source_type = "derived_source_output",
               source_reference = paste0("https://github.com/afsc-assessments/GOApollock/tree/",
                                         "aefe1692520510d55fd25db60121b292a53840a3/data/2024",
                                         " and R/tmb_fns.R. 2024 SAFE Tables 1.22-1.24."),
               notes = paste("Reproduced Model 23d with public TMB code and data.",
                             "Combined sexes, 1970-2024. Historical N, SSB and age-3+ biomass",
                             "agree at published precision. No uncertainty reconstructed.",note),
               scenario = NA_character_)
  }
  rbind(row("population","numbers_at_age_reconstructed","billion fish",report$N,
            "Beginning-year N. Do not sum with the reported rounded N."),
        row("mortality","fishing_mortality_at_age_reconstructed","per year",F,
            "Instantaneous F[y,a] = F[y] * slctfsh[y,a], normalized at age 7. This overlaps the partial rounded-N estimates.",
            "Combined fishery"))
}

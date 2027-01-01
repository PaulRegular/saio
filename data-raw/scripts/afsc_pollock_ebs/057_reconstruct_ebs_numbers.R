# Model 23.0, GetNumbersAtAge, Get_Mortality. Return a separate output
# surface and leave the published Table 24 and its derived totals unchanged.
# Run after 056. Pass the existing observations for this assessment only.
ebs_reconstruct_numbers <- function(outputs, root = ".") {
  id <- "afsc_pollock_ebs_2024"
  cache <- file.path(root, "source_cache/afsc_pollock_ebs", id)
  revision <- "44e0cb0ac8698e1d3954273e8aaf760d7c76cba5"
  manifest <- read.csv(file.path(root,"data-raw/provenance",id,"sources.csv"),
                       colClasses = "character")
  files <- c("pm_or.parxx","control.dat","source_pm.tpl","selvar24.dat","pm_24.dat","pm.dat")
  for (f in files) {
    path <- file.path(cache, f)
    raw <- readBin(path, "raw", n = file.size(path))
    sha <- digest::digest(raw, algo = "sha256", serialize = FALSE)
    stopifnot(identical(sha, tolower(manifest$sha256[match(f,manifest$file)])))
  }
  control <- readLines(file.path(cache, "control.dat"), warn = FALSE)
  param <- readLines(file.path(cache, "pm_or.parxx"), warn = FALSE)
  flag <- function(key) as.numeric(control[match(paste0("#", key), control) + 1L])
  M <- as.numeric(control[match("#natmort_in", control) + 1:15])
  stopifnot(identical(M, c(.9, .45, rep(.3,13))), flag("phase_natmort") < 0,
            flag("switch_temp_rec") == 0, flag("switch_pred_mort") == 0,
            flag("phase_larv") < 0, flag("use_popwts_ssb") == 1)
  get_par <- function(key) {
    start <- match(paste0("# ",key,":"), param)
    end <- min(which(seq_along(param) > start & startsWith(param, "#"))) - 1L
    scan(text = param[(start+1L):end], quiet = TRUE)
  }
  stopifnot(all(get_par("larv_rec_devs") == 0), all(get_par("resid_temp_x1") == 0),
            all(get_par("resid_temp_x2") == 0), get_par("natmort_phi") == 0,
            length(get_par("log_rec_devs")) == 61, length(get_par("log_initdevs")) == 14)
  years <- 1964:2024
  ages <- 1:15
  key <- expand.grid(age = ages, year = years)
  Frow <- subset(outputs, assessment_id == id & measure == "fishing_mortality_at_age")
  stopifnot(nrow(Frow) == nrow(key), all(Frow$unit == "per year"),
            all(Frow$fleet == "Combined fishery"), all(Frow$source_type == "native_model"),
            all(grepl(revision, Frow$source_reference, fixed = TRUE)))
  Frow <- Frow[order(Frow$year,Frow$age), ]
  F <- matrix(Frow$value, ncol = 15L, byrow = TRUE)
  stopifnot(all(Frow$age == key$age), all(Frow$year == key$year), all(F > 0),
            max(abs(rowMeans(F) - exp(get_par("log_avg_F") + get_par("log_F_devs")))) < 1e-11)
  N <- matrix(NA_real_, nrow = 61L, ncol = 15L)
  N[, 1] <- exp(get_par("log_avgrec") + get_par("log_rec_devs"))
  N[1,-1] <- exp(get_par("log_avginit") + get_par("log_initdevs"))
  for (y in 1:60) {
    survivors <- N[y,] * exp(-M - F[y,])
    N[y+1L,2:15] <- survivors[1:14]
    N[y+1L,15] <- N[y+1L,15] + survivors[15]
  }
  # Check all years including initial ages and the terminal plus group.
  # The report presents 10+ in billions. Never rescale N to force agreement.
  printed <- subset(outputs, assessment_id == id & measure == "numbers_at_age")
  printed <- printed[order(printed$year,printed$age),]
  stopifnot(nrow(printed) == 610L, all(printed$unit == "billion fish"),
            all(printed$age == rep(1:10,61)), all(printed$year == rep(years,each = 10)),
            all(printed$age_group[printed$age == 10] == "10+"))
  delta <- cbind(N[,1:9],rowSums(N[,10:15]))/1000 - matrix(printed$value,61,10,byrow=TRUE)
  stopifnot(max(abs(delta)) < .00501, sum(abs(delta) > .005) == 3L,
            max(abs(delta[,10])) <= .005, max(abs(rowSums(delta))) < .05)
  base <- paste0("https://github.com/noaa-afsc/EBS_pollock/blob/", revision, "/")
  data.frame(assessment_id = id, type = "population", measure = "numbers_at_age_reconstructed",
             fleet = NA_character_, survey = NA_character_, sex = NA_character_,
             region = NA_character_, season = NA_character_, year = key$year, age = key$age,
             age_group = ifelse(key$age == 15, "15+", NA_character_),
             value = as.vector(t(N)), se = NA_real_, lwr = NA_real_, upr = NA_real_,
             unit = "million fish", source_type = "derived_source_output",
             source_reference = paste0(base, "runs/lastyr/pm_or.parxx, control.dat, ",
                                       "../../source/pm.tpl L1772-1858, ../data/selvar24.dat. ",
                                       "2024 SAFE Tables 24 and 26."),
             notes = paste("Model 23.0 combined-sex beginning-year N. Age 1 from exp(log_avgrec + log_rec_devs),",
                           "initial ages 2-15 from exp(log_avginit + log_initdevs). Survivors N*exp(-F-M)",
                           "advance one age with ages 14 and 15 entering 15+. Same fitted parameters as F.",
                           "Do not add to the rounded Table 24 series. No uncertainty reconstructed."),
             scenario = NA_character_)
}

# Run from the SAIO root. Offline checks, no optimization or downloads.
source("R/stream_tables.R")
source("R/read_database.R")
read <- .saio_local_tables("database")$read
ids <- c("afsc_pollock_ai_2024","afsc_pollock_ebs_2024","afsc_pollock_goa_2024","joint_hake_coastal_2025")
out <- as.data.frame(read("outputs",ids,"assessment_id"))
mat <- function(rows, what, years, ages, unit) {
  y <- rows[rows$measure == what & rows$year %in% years,]
  y <- y[order(y$year,y$age),]
  stopifnot(nrow(y) == length(years)*length(ages), all(y$unit==unit),
            all(y$year == rep(years,each=length(ages))), all(y$age == rep(ages,length(years))),
            all(is.finite(y$value)), all(y$value>=0))
  if (endsWith(what, "_reconstructed")) {
    stopifnot(all(y$source_type=="derived_source_output"), all(is.na(y$se)), all(is.na(y$lwr)), all(is.na(y$upr)),
              all(y$age_group[y$age==max(ages)]==paste0(max(ages),"+")))
  }
  matrix(y$value,nrow=length(years),byrow=TRUE)
}
annual <- function(rows, what, years) {
  v <- rows[rows$measure == what & rows$year %in% years,]
  v <- v[order(v$year),]
  stopifnot(nrow(v)==length(years),all(v$year==years))
  v$value
}
from <- function(i, file) file.path("source_cache",sub("_[0-9]+$","",ids[i]),ids[i],file)
advance <- function(survivors) {
  # Next year's plus group contains survivors from two source ages.
  z <- survivors[-nrow(survivors),,drop=FALSE]
  end <- ncol(z)
  cbind(z[,seq_len(end-2L)],z[,end-1L]+z[,end])
}

# AI. Table 1A.20 plateau = 1, 1A.23 column 2 = unweighted mean across all ages.
ai <- out[out$assessment_id==ids[1],]
years <- 2008:2024
N <- mat(ai,"numbers_at_age",years,1:15,"billion fish")
F <- mat(ai,"fishing_mortality_at_age_reconstructed",years,1:15,"per year")
A <- annual(ai,"Fbar",years)
stopifnot(!any(ai$measure=="fishing_mortality_at_age"),
          !any(ai$measure=="fishing_mortality_at_age_reconstructed" & ai$year<2008),
          identical(A,c(.007,.011,.009,.009,.007,.020,.016,.006,.007,.008,.008,.006,.011,.006,.011,.014,.021)),
          max(abs(rowMeans(F)-A)) < 1e-12)
selectivity <- sweep(F,1,F[,15],"/")
s <- c(.020,.039,.081,.176,.331,.511,.740,rep(1,8))
stopifnot(max(abs(sweep(selectivity,2,s,"-"))) < 1e-12)
M <- mat(ai,"natural_mortality_at_age",years,1:15,"per year")
stopifnot(all(M==.206))
# Each source component has three decimal places. Enclose the cohort
# transitions using the half-width of each rounding interval.
d <- .0005
F_low <- outer(A-d,(s-d)/mean(s+d))
F_high <- outer(A+d,(s+d)/mean(s-d))
lower <- advance(pmax(N-d,0)*exp(-(M+d)-F_high))
upper <- advance((N+d)*exp(-(M-d)-F_low))
obs <- N[-1,-1]
stopifnot(all(lower <= obs+d), all(upper >= obs-d))
message("AI verified 255 F values and 224 cohort transitions, including 16 plus-group transitions.")

# EBS. Use the report and independent source weight/maturity products,
# rather than the forward recurrence used to reconstruct abundance.
ebs <- out[out$assessment_id==ids[2],]
years <- 1964:2024
N <- mat(ebs,"numbers_at_age_reconstructed",years,1:15,"million fish")
F <- mat(ebs,"fishing_mortality_at_age",years,1:15,"per year")
printed <- mat(ebs,"numbers_at_age",years,1:10,"billion fish")
gap <- cbind(N[,1:9],rowSums(N[,10:15]))/1000 - printed
ix <- which(abs(gap)>.005,arr.ind=TRUE)
stopifnot(max(abs(gap)) < .00501, identical(years[ix[,1]],c(1996L,2014L,1992L)),
          identical(unname(ix[,2]),c(1L,4L,9L)),
          max(abs(rowSums(N)/1000 - annual(ebs,"total_numbers",years))) <= .05,
          max(abs(N[,1] - annual(ebs,"recruitment",years))) <= 1)
dat <- readLines(from(2,"pm_24.dat"),warn=FALSE)
control <- readLines(from(2,"control.dat"),warn=FALSE)
W <- as.matrix(read.table(text=dat[81:141]))
mature <- scan(text=dat[14],quiet=TRUE)
Z <- sweep(F,2,as.numeric(control[22:36]),"+")
SSB <- drop((N*W*exp(-.25*Z)) %*% (.5*mature))
B <- rowSums((N*W)[,3:15])
stopifnot(max(abs(SSB - annual(ebs,"SSB",years))) <= 1,
          max(abs(B - annual(ebs,"biomass_by_age_group",years))) <= 1,
          max(abs(advance(N*exp(-Z))-N[-1,-1])) < 1e-7)
message("EBS verified 915 reconstructed N values, 610 printed cells and 61 annual totals, SSB, recruits and age-3+ biomass.")

# GOA. Check all estimates, including the otherwise unresolved ages 9 and
# 10+ and final year, independently against biomass and survival equations.
goa <- out[out$assessment_id==ids[3],]
years <- 1970:2024
N <- mat(goa,"numbers_at_age_reconstructed",years,1:10,"billion fish")
F <- mat(goa,"fishing_mortality_at_age_reconstructed",years,1:10,"per year")
dat <- readLines(from(3,"data_2024_pk24_12.txt"),warn=FALSE)
spawn <- as.matrix(read.table(text=dat[254:308]))
pop <- as.matrix(read.table(text=dat[374:428]))
mature <- scan(text=dat[731],comment.char="#",quiet=TRUE)
Z <- sweep(F,2,c(1.39,.69,.48,.37,.34,.30,.30,.29,.28,.29),"+")
SSB <- drop((N*spawn*exp(-.21*Z)) %*% (.5*mature))
B <- rowSums((N*pop)[,3:10])
stopifnot(max(abs(1000*N - mat(goa,"numbers_at_age",years,1:10,"million fish"))) <= .5,
          max(abs(1000*N[,1] - annual(goa,"recruitment",years))) <= .5,
          max(abs(1000*SSB - annual(goa,"SSB",years))) <= .5,
          max(abs(1000*B[8:55] - annual(goa,"total_biomass",1977:2024))) <= .5,
          max(abs(advance(N*exp(-Z))-N[-1,-1])) < 1e-10,
          max(abs(F[c(1,55),7] - c(.03098711,.15863350))) < 1e-7,
          sum(goa$measure=="fishing_mortality_at_age")==371L)
message("GOA verified 550 N, 550 F, 486 cohort transitions and all annual historical biomass and recruitment estimates.")

# Coastal hake. SS3 F_YYYY represents biomass exploitation. Compare every
# native median with the public report's rounded percentages and intervals.
hake <- out[out$assessment_id==ids[4],]
ex <- subset(hake,measure=="exploitation_rate")
ex <- ex[order(ex$year),]
starter <- readLines(from(4,"native_2025/starter.ss"),warn=FALSE)
fit <- readRDS(from(4,"fims_reference/pacific_hake.RDS"))
stopifnot(identical(as.integer(ex$year),1966:2024),all(ex$unit=="proportion"),
          all(ex$source_type=="official_machine_readable"),
          !any(hake$measure %in% c("fishing_mortality_intensity","fishing_mortality_at_age")),
          sum(hake$measure=="exploitation_fraction_at_age")==1239L,
          all(c("1 #_F_std_units","0 #_F_std_basis","2 #_min_age_summary_bio") %in% trimws(starter)),
          max(abs(ex$value - fit$mcmc[paste0("F_",1966:2024)])) < 1e-14,
          all(ex$lwr <= ex$value & ex$value <= ex$upr))
src <- readLines(from(4,"definition/SS_popdyn.tpl"),warn=FALSE)
stopifnot(grepl("F_reporting <= 1",src[1718],fixed=TRUE),
          grepl("annual_catch(y, 2) / Smry_Table(y, 2)",src[1720],fixed=TRUE))
p <- pdftools::pdf_text(from(4,"assessment_2025.pdf"))
lines <- trimws(unlist(strsplit(p[117:119],"\n")))
last <- sub("^.* +","",grep("^(19|20)[0-9]{2} +[0-9].*[0-9]$",lines,value=TRUE))
last <- last[!grepl("[A-Za-z]",last)]
stopifnot(length(last)==118L,
          max(abs(as.numeric(last[1:59])-100*ex$value)) <= .05,
          max(abs(as.numeric(sub("-.*$","",last[60:118]))-100*ex$lwr)) < 1e-10,
          max(abs(as.numeric(sub("^.*-","",last[60:118]))-100*ex$upr)) < 1e-10)
message("Hake verified 59 exploitation ratios and 118 published credible limits.")

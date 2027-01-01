# A year row in each English form begins with the printed calendar year.
sardine_panel <- function(z, pages, years, n, start = 1L) {
  x <- grep("^20[0-9][0-9] ", z$lines(pages), value = TRUE)
  x <- x[lengths(strsplit(x," ")) == n + 1L]
  m <- as.matrix(read.table(text = chartr(",",".", x[start - 1L + seq_along(years)])))
  stopifnot(all(m[,1] == years))
  m[,-1]
}

sardine_estimates <- function(z, years, f, n, ssb, annual, labels, fages, note) {
  by_age <- function(type, measure, x, unit, label) {
    z$output(type, measure, rep(years,each = ncol(x)), as.vector(t(x)), unit, label,
             age = rep(seq_len(ncol(x)) - 1L,nrow(x)), notes = "Terminal age is a plus group.")
  }
  stopifnot(all(abs(rowSums(ssb) - annual[,4]) <= 2),
            all(abs(n[,1] - annual[,2]) < 50),
            all(abs(rowMeans(f[,fages + 1]) - annual[,1]) < 0.001))
  rbind(
    by_age("mortality","fishing_mortality_at_age",f,"yr-1",labels[1]),
    by_age("population","numbers_at_age",n,"thousand fish",labels[2]),
    by_age("biomass","mature_biomass_at_age",ssb,"t",labels[3]),
    z$output("mortality","Fbar",years,annual[,1],"yr-1",labels[4],ages = paste(range(fages),collapse = "-"),notes = note),
    z$output("recruitment","recruitment",years,annual[,2],"thousand fish",labels[4],age = 0),
    z$output("biomass","total_biomass",years,annual[,3],"t",labels[4]),
    z$output("biomass","SSB",years,annual[,4],"t",labels[4]),
    z$output("catch","catch_biomass",years,annual[,5],"t",labels[4],notes = "a4a output, distinct from recorded landings."))
}

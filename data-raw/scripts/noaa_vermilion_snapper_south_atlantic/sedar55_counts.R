# SEDAR 55. Resolve supplied trip counts before considering inclusion in the
# likelihood. Fish counts are separate. No effective counts are substituted.
sedar55_counts <- function(model, path) {
  env <- new.env(parent = emptyenv())
  stopifnot(identical(load(path, envir = env), "dat_VermilionSnapper"))
  dat <- env$dat_VermilionSnapper
  num <- function(i) scan(text = sub("#.*", "", dat[i]), quiet = TRUE)
  starts <- c(lcomp.cHL.ob = 172L, lcomp.cOT.ob = 246L, lcomp.rHB.D.ob = 356L,
    lcomp.cHL.D.ob = 227L, lcomp.sFT.ob = 93L, acomp.cHL.ob = 189L,
    acomp.rHB.ob = 318L, acomp.rGN.ob = 401L, acomp.sTV.ob = 120L)
  valid <- nzchar(trimws(sub("#.*", "", dat)))
  stopifnot(setequal(names(starts), grep("[.]ob$", names(model$comp.mats), value = TRUE)),
    num(663L) == 99999, num(666L) == 99999,
    grepl("cOT len comps", dat[663L]), grepl("sFT len comps", dat[666L]),
    grepl("impute n.trips for 1992", dat[184L], fixed = TRUE))
  result <- list()
  for (key in names(starts)) {
    M <- model$comp.mats[[key]]
    i <- starts[[key]]
    meta <- utils::tail(which(valid & seq_along(dat) < i), 3L)
    years <- num(meta[1L])
    trips <- num(meta[2L])
    fish <- num(meta[3L])
    raw <- do.call(rbind, lapply(i + seq_len(nrow(M)) - 1L, num))
    stopifnot(identical(years, as.numeric(rownames(M))), length(trips) == nrow(M),
      length(fish) == nrow(M), all(trips > 0), all(fish > 0),
      identical(dim(raw), dim(M)), max(abs(M - raw)) < 1e-10)
    row <- match(years, model$t.series$year)
    observed <- model$t.series[[sub("[.]ob$", ".n", key)]][row]
    sample <- model$t.series[[sub("[.]ob$", ".nfish", key)]][row]
    excluded <- key %in% c("lcomp.cOT.ob", "lcomp.sFT.ob")
    if (excluded) {
      stopifnot(all(observed == -99999), all(sample == -99999), all(trips < 99999))
    } else {
      stopifnot(identical(as.numeric(observed), trips), identical(as.numeric(sample), fish))
    }
    result[[key]] <- list(years = years, trips = trips, fish = fish, excluded = excluded,
      reference = paste0("bamExtras c3e80505343e8f8bc1881d23afb68db54aed362c",
        " dat_VermilionSnapper.RData lines ", meta[1L], "-", i + nrow(M) - 1L))
  }
  result
}

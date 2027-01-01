# The forms repeat table numbers between sections. Anchor each block by its caption.
saf_panel <- function(lines, caption, years, n) {
  start <- which(startsWith(lines, caption))
  stopifnot(length(start) == 1L)
  z <- lines[seq.int(start + 1L, length(lines))]
  z <- grep("^(19|20)[0-9]{2} (NA|[0-9])", z, value = TRUE)[seq_along(years)]
  d <- read.table(text = gsub(",", "", z), na.strings = "NA")
  stopifnot(identical(d[[1]], years), ncol(d) == n + 1)
  as.matrix(d[-1L])
}

saf_biology <- function(z, ages, mortality, maturity, m_ref, mat_ref) {
  stopifnot(length(ages) == length(mortality), length(ages) == length(maturity))
  rbind(z$input("M", "natural_mortality_at_age", "per_year", NA, ages,
                mortality, "yr-1", m_ref),
        z$input("maturity", "maturity_at_age", "proportion", NA, ages,
                maturity, "proportion", mat_ref))
}

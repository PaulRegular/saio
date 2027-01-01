source("data-raw/scripts/shared/assessment_rasters.R")

ling_34_figures <- function(path) {
  ling <- figure_file(path, "5c8f67ce8a81ffb6df5e6192bc71f5034c8302f43b10fd5c9c1bc25cfa2b6790")
  # Fig. 14, upper panel. Ticks 1970, 2020 at x=215.5, 2089.5.
  # Zero and 150 thousand tonnes at y=1282.5 and 81.5.
  x <- 215.5 + (1972:2025 - 1970) * (2089.5 - 215.5) / 50
  x[c(1, length(x))] <- c(291, 2276)  # first and last drawn column
  l <- read_band(ling(2306011, 30345, 2400, 1500, c(2305321, 212)),
                 x, 1282.5, 1201 / 150, 30:1270, 110, 235)
  # Check against Table 9 and the start at unfished biomass, in thousands.
  stopifnot(max(abs(unlist(l[54, ]) - c(66.638, 50.671, 94.693))) < 0.1,
    abs(l$value[1] - 114.384) < 0.2, which.min(l$value) %in% 29:32)
  figure_rows("mpi_ling_lin34_2025", "biomass", "SSB", 1972:2024,
    round(l[1:53, ] * 10) * 100, "tonnes",
    "Fisheries New Zealand FAR 2025/48, p. 21, Figure 14 upper panel",
    paste("Base model posterior median and 95% credible limits.",
          "Read in thousands of tonnes and converted to tonnes, rounded to 100 t.",
          "Reading precision about 200 t away from steep changes."),
    region = "Chatham Rise")
}

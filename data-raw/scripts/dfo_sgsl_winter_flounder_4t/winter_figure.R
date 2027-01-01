source("data-raw/scripts/shared/assessment_rasters.R")

winter_figure <- function(path) {
  winter <- figure_file(path, "882987a1e1ff8a17953381e4062c76bfcc25ca2a460a27f8549ccf4b6a504253")
  # Fig. 47. First and last of 44 bars. Rows 589 and 37 mark 0 and 0.05.
  img <- winter(8123670, 36462, 1180, 708)
  rates <- vapply(seq(187, 1110, length.out = 44), function(x) {
    tops <- vapply(round(x) + (-2:2), function(j) {
      min(which(img[31:580, j + 1] < 145)) + 29
    }, numeric(1))
    stopifnot(all(is.finite(tops)), diff(range(tops)) <= 1)
    (589 - median(tops) - 0.5) * 0.05 / 552
  }, numeric(1))
  stopifnot(which.max(rates) == 19, which.min(rates) == 12,
    abs(max(rates) - 0.049) < 0.0005)
  figure_rows("dfo_sgsl_winter_flounder_2017", "mortality",
    "fully_selected_fishing_mortality", 1973:2016, round(rates, 4), "per year",
    "DFO Research Document 2019/026, p. 87, Figure 47 and pp. 18-19",
    paste("Model 2 fully recruited F read from bars to about 0.0001 per year.",
          "The text and plotted peaks differ slightly. No age averaging or scaling applied."),
    region = "NAFO 4T")
}

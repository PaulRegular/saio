# Figure 2.1. Combined-region stacked harvest heights in tonnes.
harvest_panel <- function(page, rows, zero, scale, ref_id) {
  fig <- render(page)
  y <- vapply(round(seq(190, 677, length.out = 73)), function(x) {
    coloured <- fig[rows, x, 1:3]
    delta <- apply(coloured, 1, max) - apply(coloured, 1, min)
    min(rows[delta > .08])
  }, 0)
  input("catch", "total_biomass", "biomass", round((zero-y)/scale), "tonnes",
        ref(ref_id), year = 1945:2017, fleet = "All", origin = "digitized",
        change = "Top of the coloured stack at 100 dpi, nearest tonne.",
        note = "Moreton and Fraser combined. Estimated harvest across gears.")
}

# Read open circle centres. Prioritise the dark perimeter around a
# light centre, rejecting the thin lines joining neighbouring symbols.
points_panel <- function(fig, rows, x0, x1, n, zero, scale) {
  # Remove long horizontal reference lines before locating open centres.
  reference <- rows[rowSums(fig[rows,,1] < .6) > 150]
  fig[reference,,1] <- 1
  y <- vapply(round(seq(x0, x1, length.out = n)), function(x) {
    scores <- sapply(x + (-1:1), function(i) {
      fig[rows,i,1] - (fig[rows-2,i,1] + fig[rows+2,i,1] +
                        fig[rows,i-2,1] + fig[rows,i+2,1]) / 4
    })
    stopifnot(max(scores) > .18)
    rows[which.max(apply(scores, 1, max))]
  }, 0)
  (zero-y)/scale
}
cpue_panel <- function(fig, rows, x0, x1, first, zero, scale, region, gear, ref_id) {
  y <- points_panel(fig, rows, x0, x1, 2018-first, zero, scale)
  m <- input("index", "relative_biomass_index", "index_scale", round(y, 1), "kg/day",
             ref(ref_id), year = first:2017, survey = paste(region, gear), origin = "digitized",
             change = "Open point centres at 100 dpi to 0.1 kg/day.",
             note = "Fishery-dependent standardised catch rate.")
  m$region <- region
  m
}
population_panel <- function(fig, rows, x1, zero, scale, measure, ref_id) {
  y <- points_panel(fig, rows, 181, x1, 73, zero, scale)
  rec <- measure == "recruitment"
  out(if (rec) "recruitment" else "biomass", measure, round(y, if (rec) 1 else -1),
      if (rec) "million fish" else "tonnes", ref(ref_id), year = 1945:2017, origin = "digitized",
      note = "Combined regions. Open points at 100 dpi, rounded to 10 tonnes or 0.1 million fish.")
}

# Run at the SAIO root. The PDF must match the source manifest.
stock <- "qld_dusky_flathead_east_coast"
id <- "qld_dusky_flathead_east_coast_2022"
manifest <- read.csv("data-raw/provenance/qld_dusky_flathead_east_coast_2022/sources.csv")
report <- file.path("source_cache", stock, id, manifest$file)
bytes <- readBin(report, "raw", n = manifest$bytes)
stopifnot(file.size(report) == manifest$bytes,
          digest::digest(bytes, algo = "sha256", serialize = FALSE) == manifest$sha256)
pages <- pdftools::pdf_text(report)
lines <- function(page) strsplit(pages[page], "\n")[[1]]
ref <- function(location) paste("Queensland DAF Queensland east coast dusky flathead (2022)", location)
stocks <- data.frame(stock_id = stock, charbonneau_id = NA, authority = "Queensland DAF",
  authority_stock_id = "Queensland east coast dusky flathead", scientific_name = "Platycephalus fuscus",
  common_name = "Queensland east coast dusky flathead", area = "Queensland east coast",
  region = "Eastern Australia", ocean = "Southwest Pacific",
  notes = "Assessment unit defined in the Queensland report.")
assessments <- data.frame(assessment_id = id, stock_id = stock, assessment_year = 2022,
  terminal_year = 2020, estimate_terminal_year = 2021, assessment_type = "full_assessment",
  model_family = "Stock Synthesis", model_version = "3.30.18.00", is_current = TRUE, is_applied = TRUE,
  framework_year = NA, assessment_url = manifest$url, framework_url = NA,
  data_url = manifest$url, model_url = NA, repository_url = NA,
  assumptions_status = "partial", inputs_status = "partial", outputs_status = "partial",
  notes = "Base scenario covering the whole Queensland east coast supersedes the 2019 South East Queensland assessment. Beginning-2021 biomass uses 2020 terminal data.")
render <- function(page, dpi = 100) {
  suppressMessages(pdftools::pdf_render_page(report, page, dpi = dpi, numeric = TRUE))
}
input <- function(type, measure, basis, value, unit, ref, year = NA, age = NA,
                  fleet = NA, survey = NA, sex = NA, note = NA, origin = "official_table",
                  change = NA, group = NA) {
  data.frame(assessment_id = id, type, measure, basis, fleet, survey, sex,
             region = NA, season = NA, year,
             year_basis = ifelse(is.na(year), NA, "model_year"), age, value, unit,
             sampling_time = NA, source_type = origin, source_reference = ref,
             transformation = change, notes = note, observation_id = group, length_bin = NA,
             length_bin_lower = NA, length_bin_upper = NA, sample_size = NA,
             age_error = NA, partition = NA, weight_bin = NA)
}
out <- function(type, measure, value, unit, ref, year = NA, se = NA, lwr = NA, upr = NA,
                sex = NA, note = NA, origin = "official_table", scenario = "base") {
  data.frame(assessment_id = id, type, measure, fleet = NA, survey = NA, sex,
             region = NA, season = NA, year, age = NA, age_group = NA, value,
             se, lwr, upr, unit, source_type = origin, source_reference = ref,
             notes = note, scenario)
}
setting <- function(component, setting, value, ref, fleet = NA, survey = NA, note = NA) {
  data.frame(assessment_id = id, component, fleet, survey, sex = NA, region = NA,
             season = NA, setting, value, source_reference = ref, notes = note)
}


assumptions <- rbind(
  setting("model", "base_case", "Scenario 1. Two sexes, 1901-2020, SS 3.30.18.00.", ref("Table 2.3 and Section 2.5")),
  setting("catch", "harvest", "Method 2 reconstruction. Retention maximum 0.97 and discard mortality 0.20.", ref("Table 2.3")),
  setting("catch", "composition", "Lengths by sex in 1 cm bins and conditional age-at-length. Sample counts precede reweighting.", ref("Section 2.4.4 and Appendix A.1")),
  setting("catch", "selectivity", "Blocks 1901-2002 and 2003-2020. Tunnel shares gillnet selectivity, commercial line shares recreational line.", ref("Sections 2.5 and 3.2.3")),
  setting("index", "CPUE", "Imputed mesh size and net length. Tunnel net rates in 2017-2020 excluded.", ref("Table 2.3 and Figure 3.3")),
  setting("biology", "weight_kg", "Total length in cm. Male 2.76e-6 TL^3.223. Female 2.09e-6 TL^3.282.", ref("Section 2.4.3")),
  setting("biology", "growth", "Sex-specific von Bertalanffy with common size at age 1+.", ref("Section 2.5")),
  setting("biology", "fecundity", "0.168 TL^3.787 with total length in cm.", ref("Section 2.4.2")),
  setting("mortality", "natural_mortality", "Female M fixed at 0.75 per year. Male M estimated. Both age invariant.", ref("Tables 2.3 and 3.1")),
  setting("recruitment", "form", "Beverton-Holt with estimated steepness.", ref("Table 3.1"))
)


# Figure 3.2 lower panel. All-sector height of the Method 2 stack.
fig <- render(31, 300)
harvest <- vapply(round(seq(390, 2137, length.out = 120)), function(x) {
  rows <- 1000:1428
  col <- fig[rows, x, 1:3]
  colour <- apply(col,1,max) - apply(col,1,min) > .15
  if (!any(colour)) return(NA_real_)
  round((1429-min(rows[colour])) * 200/375, 1)
}, 0)
# Figure 3.3. Use the imputed (blue) standardisations, omitting the
# four terminal years of tunnel net observations per Table 2.3.
fig <- render(32, 200)
blue <- function(years, x0, x1, fleet) {
  y <- vapply(round(seq(x0,x1,length.out=length(years))), function(x) {
    rows <- 336:622
    rgb <- fig[rows, x, 1:3]
    ink <- rows[rgb[,3] - rgb[,1] > .20]
    if (!length(ink)) return(NA_real_)
    round((742-median(ink))*30/458,1)
  }, 0)
  ok <- is.finite(y)
  input("index", "relative_biomass_index", "index_scale", y[ok], "kg/day",
        ref("Figure 3.3 p. 22"), survey = fleet, year = years[ok], origin = "digitized",
        change = "Blue line at 200 dpi to 0.1 kg/day.", note = "Standardised fishery CPUE with missing gear information imputed.")
}
index <- rbind(blue(1988:2020,303,785,"Com_Gillnet"), blue(1998:2016,1083,1353,"Com_Tunnel"))


# Tables A.1-A.2 give raw sample counts, including reported zeros.
samples <- function(part, sexes, label) {
  rows <- grep("^ +20[0-9]{2} +[0-9]", lines(51), value = TRUE)
  z <- read.table(text = rows[(1:14) + (part-1)*14])
  stopifnot(identical(z$V1, 2007:2020), ncol(z) == length(sexes)*3+1)
  fleet <- rep(c("Com_Gillnet", "Com_Tunnel", "Rec_Line"), each = length(sexes))
  do.call(rbind, lapply(seq_along(fleet), function(i) {
    input("catch", "composition_sample_count", "numbers", z[[i+1]], "fish",
      ref(paste0("Table A.",part," p. 41")), year = z$V1, fleet = fleet[i],
      sex = rep(sexes,3)[i], group = label,
      note = paste(label, "raw sample size before weighting. Not catch in numbers."))
  }))
}
aged <- samples(1, c("M","F"), "age")
measured <- samples(2, c("M","F","U"), "length")
inputs <- rbind(
  input("catch", "total_biomass", "biomass", harvest, "tonnes", ref("Figure 3.2 p. 21, lower panel"),
        fleet = "All", year = 1901:2020, origin = "digitized",
        change = "Read Method 2 stacked total at 300 dpi. Approximately 0.53 tonnes per pixel.",
        note = "Estimated harvest, all sectors. Includes extrapolated early history."),
  index, aged, measured,
  input("biology", "maturity_at_age", "proportion", c(0,0,0,.05,.35,.65,rep(1,11)),
        "proportion", ref("Section 2.4.2 and Figure A.3"), age = 0:16, origin = "official_document",
        note = "Fully mature from age 6 to end of Figure A.3."))
inputs$year_basis[!is.na(inputs$year)] <- "calendar_year"
stopifnot(abs(mean(tail(harvest, 5))-137) < 2)

# Retain reported SS parameter names and scales.
fields <- strsplit(trimws(lines(36)[5:22]), " +")
est <- vapply(fields, function(x) as.numeric(tail(x,2)), numeric(2))
measures <- vapply(fields, function(x) paste(head(x,-2),collapse="_"), "")
stopifnot(est[1,1] == 27.067, est[2,18] == .96)
parameters <- out("parameter", measures, est[1,],
  c("cm TL","cm TL","per year","ratio","ratio","per year","cm TL","per year","ratio","ratio",
    "SS log scale","ratio",rep(c("cm TL","SS scale","SS scale"),2)),
  ref("Table 3.1 p. 26"), se = est[2,], sex = c(rep("F",5),rep("M",5),rep(NA,8)),
  note = "Base case estimates on the printed parameter scales.")
parameters$fleet[13:18] <- rep(c("Com_Gillnet","Rec_Line"),each=3)
outputs <- rbind(parameters,
  out("biomass", "spawning_biomass_ratio", c(.30,.46), "ratio", ref("Section 3.2.5 p. 29"),
    year = c(2000,2021), origin = "official_document",
    note = "Published percentages divided by 100. Relative to unfished. 2021 is beginning of year."))


records <- list(stocks = stocks, assessments = assessments, assumptions = assumptions,
                inputs = inputs, outputs = outputs)
for (name in names(records)) {
  path <- file.path("database", paste0(name, ".csv"))
  stopifnot(identical(names(records[[name]]), names(read.csv(text = readLines(path, n = 1L)))))
}
print(vapply(records, nrow, integer(1)))
if ("--write" %in% commandArgs(TRUE)) {
  stopifnot(!stock %in% read.csv("database/stocks.csv")$stock_id,
            !id %in% read.csv("database/assessments.csv")$assessment_id)
  for (name in names(records)) {
    write.table(records[[name]], file.path("database", paste0(name, ".csv")), sep = ",",
                qmethod = "double", row.names = FALSE, col.names = FALSE, na = "", append = TRUE)
  }
}

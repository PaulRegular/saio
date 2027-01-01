# Source files required. Run after the stock-specific and shared imports.
source("data-raw/scripts/shared/us_bam_compositions.R", local = TRUE)
source("data-raw/scripts/shared/us_pacific_ageing.R", local = TRUE)
bam <- us_bam_compositions("verify")
pac <- us_pacific_ageing("verify", getOption("saio.source_cache", "source_cache"))

stopifnot(nrow(bam$inputs) == 12728L, nrow(bam$outputs) == 121L,
  nrow(pac$inputs) == 3562L, all(pac$inputs$value >= 0),
  all(pac$inputs$value[pac$inputs$measure == "ageing_error_sd"] > 0))
comps <- bam$inputs[bam$inputs$measure != "age_error_probability", ]
age <- comps[comps$measure == "proportion_at_age", ]
len <- comps[comps$measure == "proportion_at_length", ]
stopifnot(nrow(age) == 4017L, nrow(len) == 6757L, all(comps$sample_size > 0),
  !anyNA(age$year), all(is.na(len$age)), all(is.na(age$length_bin)),
  sum(is.na(len$year)) == 188L,
  all(is.na(len$year) == grepl("Pooled years",len$notes, fixed = TRUE)),
  !any(grepl("[.]pr|[.]neff", comps$source_reference)),
  !any(grepl("red_snapper_2024", comps$assessment_id, fixed = TRUE)))
groups <- split(comps, paste(comps$assessment_id, comps$observation_id))
totals <- vapply(groups, function(d) sum(d$value), numeric(1))
stopifnot(all(abs(totals - 1) <= .02501), any(abs(totals - .975) < 1e-8),
  all(vapply(groups, function(d) length(unique(d$sample_size)) == 1 &&
    !anyDuplicated(d[c("age","length_bin")]), logical(1))))
for (name in c("red_grouper","red_porgy","spanish_mackerel")) {
  rec <- bam$outputs[grepl(name,bam$outputs$assessment_id,fixed=TRUE), ]
  yrs <- switch(name,red_grouper=1976:2015,red_porgy=1972:2017,spanish_mackerel=1986:2020)
  stopifnot(identical(as.integer(rec$year), yrs), all(rec$age == as.integer(name!="spanish_mackerel")),
    all(rec$unit == "fish"), all(rec$value > 0), all(is.na(rec$se)))
}
for (key in split(pac$inputs, paste(pac$inputs$assessment_id,pac$inputs$age_error))) {
  m <- key[key$measure == "age_error_mean_age", ]
  sd <- key[key$measure == "ageing_error_sd", ]
  stopifnot(identical(as.integer(m$age), 0:max(m$age)), identical(m$age, sd$age))
}
petrale <- pac$inputs[pac$inputs$assessment_id == "noaa_petrale_sole_pacific_coast_2023", ]
stopifnot(setequal(petrale$age_error,c(2,3,4,5,7)),
  sum(pac$inputs$assessment_id == "noaa_uswc_rougheye_blackspotted_2025") == 1974L)
message("Matched BAM and Stock Synthesis source checks passed.")

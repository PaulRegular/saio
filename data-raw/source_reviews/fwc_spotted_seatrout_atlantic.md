# Spotted seatrout, Florida Atlantic coast

## `fwc_spotted_seatrout_atlantic_2024`

The [2024 Florida assessment](https://myfwc.com/media/egkmi3c5/seatrout-assessment-2024.pdf) estimates separate coastal populations using Stock Synthesis 3.30.22.1. The Atlantic base model spans 1986–2023 with two sexes and ages 0–8+. Section 2.1.5 gives maturity on model ages for both coasts. The female proportions mature at ages 0, 1 and 2+ are 0, 0.83 and 1. Table 3 reports the separate Lorenzen schedules by coast and sex through age 12. The model scales M internally over ages 2–12 with a target of 0.45 per year.

Tables 4 and 7–8 distinguish commercial pounds from recreational fish. Recreational dead releases already incorporate 8% mortality. Retained plus dead numbers agree with total removals to within one fish. Tables 5, 6 and 11 give observed lengths in centimetres. The importer assigns each printed count by its row and year position, omitting blank cells. These counts describe samples. Age data in the model are conditional on length. Table 14 gives separate Francis weights for the two likelihoods.

Tables 9, 10 and 12 distinguish the recreational CPUE CV from the log-scale errors for the two seine series. Tables 15–16 give mean F at ages 2–4 and its standard error, biomass in metric tonnes and numbers in thousands. The 2023 female SSB is 892 tonnes. Published abundance can fall below age-0 recruitment, so its exact timing and age coverage need confirmation before comparing with a beginning-of-year total.

The conditional age matrices, other composition samples, effective sample sizes and exact survey offsets remain unresolved. No annual ages were inferred from length frequencies.

The [source manifest](../provenance/shared/fwc_spotted_seatrout_2024/sources.csv) identifies the English report used for this partial import. Restore it to `source_cache/shared/fwc_spotted_seatrout_2024/` and run `source("data-raw/scripts/fwc_spotted_seatrout_atlantic/import_2024.R")` from the repository root for a read-only extraction. The importer checks the file size and SHA-256 before reading the tables.

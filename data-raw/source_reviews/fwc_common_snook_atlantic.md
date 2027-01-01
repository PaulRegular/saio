# Common snook, Florida Atlantic coast

## `fwc_common_snook_atlantic_2020`

The [Florida Fish and Wildlife Conservation Commission assessment](https://myfwc.com/media/26711/snook-assessment-2020.pdf) reports separate Atlantic and Gulf ASAP models. The Atlantic run covers 1986–2019, ages 1–12+. The single recreational fleet combines landings with dead discards. Tables 3.1–3.2 report fish counts before conversion to the tonnage used in the likelihood. Dead releases already include 2.13% mortality. The two components sum to reported removals within one fish.

Tables 3.5, 4.2 and 4.3 provide the standardized MRIP and monitoring indices and CVs. The mean column precedes the within-series normalization in Figure 5.1. Only the age-1 survey is a single-age observation. The 2+ series is pooled. The age samples in Table 3.4 do not supply annual proportions. The assessment uses female proportion as a proxy for maturity in this sex-changing species. The Atlantic spawning fraction is 0.5 and the mortality schedule is scaled to 0.20 per year.

Tables 5.1 and 5.3–5.5 give age-7 F, age-1 recruitment in thousands and biomass in tonnes. The 2019 base SSB is 2,582 tonnes. Tables 5.4 and 5.5 agree for every year. Keep asymptotic standard errors separate from posterior means, medians and 95% bounds.

Annual fleet age proportions, the four weight matrices, exact age-specific mortality and female schedules, survey offsets and the full reweighting sequence remain unresolved.

The [source manifest](../provenance/shared/fwc_common_snook_2020/sources.csv) identifies the English report used for this partial import. Restore it to `source_cache/shared/fwc_common_snook_2020/` and run `source("data-raw/scripts/fwc_common_snook_atlantic/import_2020.R")` from the repository root for a read-only extraction. The importer checks the file size and SHA-256 before reading the tables.

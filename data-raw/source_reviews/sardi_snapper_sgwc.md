# Spencer Gulf / West Coast snapper

## Stock and report choice

`sardi_snapper_sgwc_2022` covers the SG/WCS biological stock in South Australia.
[Drew et al. (2022), SARDI Research Report 1155](https://www.pir.sa.gov.au/__data/assets/pdf_file/0007/429028/snapper-stock-assessment-2022.pdf)
defines this unit in Table 2-1 as Marine Fishing Areas 1–33. The survey covered only part of Spencer Gulf and did not cover the full West Coast.

[PIRSA](https://pir.sa.gov.au/sardi/snapper-recovery/previous-snapper-research/stock-assessment-and-management)
reports that the stock moved from depleted in 2022 to recovering in 2025.
The [2025 report](https://pir.sa.gov.au/__data/assets/pdf_file/0010/500320/snapper-stock-assessment-report-2025.pdf)
could not be verified during this review on 31 December 2026. Direct PDF
requests returned HTTP 403. This is a partial import of the earlier detailed
assessment of the same stock. None of the newer results enter this run.

The 2022 English report was available as indexed text. The original PDF
could not be cached. The [manifest](../provenance/shared/sardi_snapper_2022/sources.csv)
identifies two tracked numeric transcriptions and source table excerpts in
`source_cache/shared/sardi_snapper_2022/`. Checksums refer to those files.
The [stock importer](../scripts/sardi_snapper_sgwc/import_sardi_snapper_sgwc_2022.R)
uses the transcriptions and runs from the repository root.

## Inputs and assumptions

SnapEst followed cohorts in half-year steps from October 1983 through
March 2022. Each cohort is split by length within age. Codes 5–48+ are
half-year ages, beginning at age two. The model fixes M at 0.05 in
the half-year transition and estimates age-two recruitment by cohort.
Appendix 9.4.6 describes a minimum of 1,000 recruits for 2019 and 2020.
Those limits are recorded as assumptions, not estimated recruit counts.

The daily egg production method (DEPM) supplied four summer spawning
biomass estimates, with reported SEs in tonnes (Tables 4-1 and 4-7).
December surveys began in 2013. Expanding into southern Spencer Gulf changed the survey footprint in 2019.
The year is the starting year of the October–September cycle. The model
compared the survey to biomass halfway through October–March, or 0.25
of the cycle. The SE rows describe survey uncertainty. Equation 9.4.11
uses a normal likelihood with fixed SDs, but the numerical settings
could not be independently checked.

Table 5-1 supplies a multiplier for predicted legal-size biomass within
the survey footprint. Keep the estimates on their original survey scale.
The report uses commercial catch from October 2018 to March 2019 for
all three later multipliers. These are spatial weights, not catch inputs
for 2019 and 2021. Its printed 0.4421 and 0.5445 differ slightly from the ratios of the integer kg columns, which round to 0.4420 and 0.5444.
The importer preserves the printed multipliers.

Handline CPUE in kg per fisher-day was fitted through 2013/14.
The full half-year series, sector catches, corrected handline and longline
age counts, and length moments were not recovered. The model removes
commercial catch in kg and charter and recreational catch in numbers.
Adult sampling removals during the closure preclude treating missing catch
as zero. The empirical weight–length curve and maturity for egg production
are assumptions. Survey mean female weights do not give population weights
at age.

## Results

The executive summary, Table E-1 and sections 5.3.1 and 7.2.1 give
selected annual fishable biomass estimates for fish of legal size
(380 mm), including 543 t (SE 65 t) in 2022.
The 2005 peak of 5,244 t has SE 103 t in the summary and 104 t in section 7.2.1. Both values are transcribed and the canonical SE is blank.
The harvest fraction in Table E-1 belongs to 2021. Relative egg production
in 2022 is 2 percent of the unfished projection. Neither indicator is an
instantaneous mortality or a spawning biomass estimate. The figures could
not be inspected at sufficient resolution to recover complete annual paths
or confidence intervals.

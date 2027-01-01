# Gulf St Vincent snapper

## Stock and report choice

`sardi_snapper_gsv_2022` covers the GSVS biological stock in South Australia.
[Drew et al. (2022), SARDI Research Report 1155](https://www.pir.sa.gov.au/__data/assets/pdf_file/0007/429028/snapper-stock-assessment-2022.pdf)
defines this unit in Table 2-1 as Marine Fishing Areas 34–36, 40–43, 44A and 44B. Area 44B also appears in the South-East management zone. The South-East region belongs to the Western Victorian stock and is excluded here.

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
The [stock importer](../scripts/sardi_snapper_gsv/import_sardi_snapper_gsv_2022.R)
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
The first two surveys were in December 2014 and 2018. The 2019 and 2021 survey labels include Investigator Strait and refer to January 2020 and January 2022.
The year is the starting year of the October–September cycle. The model
compared the survey to biomass halfway through October–March, or 0.25
of the cycle. The SE rows describe survey uncertainty. Equation 9.4.11
uses a normal likelihood with fixed SDs, but the numerical settings
could not be independently checked.

Table 5-1 supplies a multiplier for predicted legal-size biomass within
the survey footprint. Keep the estimates on their original survey scale.
The report uses commercial catch from October 2018 to March 2019 for
all three later multipliers. These are spatial weights, not catch inputs
for 2019 and 2021. The 2014 table gives 0.9950 although 216,934 / 217,873 rounds to 0.9957. The final two surveys cover the full model stock.
The importer preserves the printed multipliers.

Handline CPUE in kg per fisher-day was fitted through 2014/15.
The full half-year series, sector catches, corrected handline and longline
age counts, and length moments were not recovered. The model removes
commercial catch in kg and charter and recreational catch in numbers.
Adult sampling removals during the closure preclude treating missing catch
as zero. The empirical weight–length curve and maturity for egg production
are assumptions. Survey mean female weights do not give population weights
at age.

## Results

The executive summary, Table E-1 and sections 5.3.2 and 7.2.2 give
selected annual fishable biomass estimates for fish of legal size
(380 mm), including 368 t (SE 79 t) in 2022.
Table E-1 confirms the executive summary’s 2022 estimate and SE. Section 7.2.2 gives the 2011 peak and 2020 low.
The harvest fraction in Table E-1 belongs to 2021. Relative egg production
in 2022 is 2 percent of the unfished projection. Neither indicator is an
instantaneous mortality or a spawning biomass estimate. The figures could
not be inspected at sufficient resolution to recover complete annual paths
or confidence intervals.

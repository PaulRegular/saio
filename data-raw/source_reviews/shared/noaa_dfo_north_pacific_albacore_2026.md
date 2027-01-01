# North Pacific albacore: NOAA/DFO cross-agency review

## Identity and current assessment

NOAA Stock SMART ID 11682 (`Thunnus alalunga`, Albacore - North Pacific) and the DFO Pacific Sustainability Survey entry (`Albacore Tuna - North Pacific`) refer to the same shared North Pacific stock assessed by the International Scientific Committee for Tuna and Tuna-like Species (ISC). The 2026 ISC assessment defines one stock from the equator to 55 degrees N, between 120 degrees E and 100 degrees W. Canada is an ISC member and contributed fishery data. Both inventory rows match the stock `north_pacific_albacore`.

The current production run is the ISC 2026 benchmark (ISC/26/ANNEX/08), using data through 2024 and Stock Synthesis 3.30.24. It supersedes the 2023 assessment. NOAA Stock SMART's inventory snapshot still lists assessment year 2023, and DFO's 2025-26 tuna plan also predates the 2026 assessment; neither inventory date is treated as current-run evidence. The ISC report says the base model converged with a final gradient of 2.723e-04, after 50 runs from different starting values because the likelihood surface was bumpy. The report concludes the base case likely reached a global minimum.

## Observations and biological assumptions

The official model is a quarterly, age- and sex-structured Stock Synthesis model. It fits three observation types: fishery-specific catch, relative abundance, and length compositions. Fleet catch is compiled by calendar year and quarter for 1994-2024 in original units of metric tonnes or thousands of fish. The base case fits one relative abundance index: standardized Japanese longline CPUE, Area 2, Quarter 2 (F10), for 1996-2024. This is a fishery index rather than a survey. Length compositions are fitted for selected fisheries, with fleet-specific sample-size multipliers and several mirrored selectivities.

The base-case observation data are not age-disaggregated: no fishery catch-at-age or age-composition likelihood and no age-specific abundance index are reported. Model-derived catch-at-age is not an observed catch input. The assessment's publicly available numerical report and figures cannot turn length compositions into observed age compositions without source-supported age-length sampling arrays. ISC's assessment-data page says access to stock assessment data files requires a non-disclosure agreement; no native run data bundle was found in the reviewed public material.

## `north_pacific_albacore_2026`

The age-specific life history schedules and Table 10.13 base outputs qualify this shared stock for partial import. Fixed growth differs by sex. Seasonal length–weight relationships apply to both sexes. Section 4.2.8 explicitly gives female maturity at age 5 and 6+ only. The model recruits and spawns in the second quarter.

Table 10.4 and the executive summary agree on fixed M of 0.48 and 0.39 per year for age-3+ females and males, respectively. The methods on page 39 instead give 0.49 and 0.38. Retain the tabulated schedule, flag this discrepancy and verify the native file if it becomes accessible.

The F10 index and standardization CVs come from Table 10.2. Table 10.10 separates the additive 0.189 from the published CVs, giving an adjusted mean of 0.20. Table 10.11 gives fleet variance adjustments for length data. The three all-nation catches on page 29 are source totals only. Quarterly fleet catches and size compositions remain unresolved.

Table 10.13 distinguishes first-quarter age-1+ biomass and second-quarter female SSB in tonnes. Recruitment uses thousands of fish. Page 11 gives rounded 95% limits for three large cohorts in millions, converted to thousands. The fishing-intensity column headed F%SPR has a conflicting 1−SPR caption. Preserve the printed percentages. The 2021–2023 mean of 65.6 agrees with the 66% SPR in the executive summary. Avoid treating these figures as instantaneous mortality.

## Sources

- [ISC 2026 North Pacific albacore assessment, Annex 8](https://www.isc.fra.go.jp/pdf/ISC26/ISC26_ANNEX_08-Stock_Assessment_Report_for_Albacore_Tuna_in_the_North_Pacific_Ocean_v1.pdf)
- [ISC stock assessment reports and data-file access note](https://isc.fra.go.jp/reports/stock_assessments.html)
- [NOAA Stock SMART](https://www.fisheries.noaa.gov/resource/tool-app/stock-smart)
- [DFO Pacific Tuna 2025-26 IFMP summary](https://www.pac.dfo-mpo.gc.ca/fm-gp/mplans/tuna-thon-ifmp-pgip-sm-eng.html)
- [IATTC 2026 assessment executive summary](https://www.iattc.org/GetAttachment/a10c525a-36ad-451b-b0fc-f52c532b0281/SAC-17-INF-I_ISC_ALBWG_2026_NPALB_StockAssessment_Executive_Summary_IATTC_SAC_DRAFT-EN.pdf)

The 2026 ISC Annex PDF and checksum manifest are cached under `source_cache/shared/isc_north_pacific_albacore/`.

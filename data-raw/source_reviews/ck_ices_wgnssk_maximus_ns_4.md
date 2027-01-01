# North Sea turbot source review

## Assessment selected

The stock is ICES `tur.27.4`, North Sea turbot (*Scophthalmus maximus*), matched to the existing Charbonneau–Keith record `ck_ices_wgnssk_maximus_ns_4`. The existing stock record was corrected to the official scientific and common names while retaining its stable stock ID. The selected detailed assessment remains the final 2025 WKBNSCS benchmark model, run M9 (Fixed Lorenzen's M), with data through 2023. It is retained as the current detailed record. The M9 run was not the model used for 2025 advice.

The separate 2026 advice assessment now includes detailed age tables. Its original `ices_turbot_north_sea_2026_summary` identifier and selection flags are unchanged. The 2023 SSB is 3564.575 t in M9 and 4685 t in the 2026 assessment. Keep these runs separate.

## Sources and local cache

- [WKBNSCS 2025 report](https://doi.org/10.17895/ices.pub.28715180), Turbot in Subarea 4, especially Tables 2.2, 2.5–2.8 and Section 2.6. The report identifies run 9* as the final benchmark model.
- [Final M9 fitted object](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/tur4.m9/run/model.RData), corresponding data object and configuration under the same public `tur4.m9` run directory.
- [ICES 2026 Advice View](https://asd.ices.dk/viewAdvice/5097) and [2026 Stock Assessment Graphs source table, key 22472](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22472).

The report, fitted object, configuration, native input files and 2026 summary pages are cached locally under the gitignored `source_cache/ck_ices_wgnssk_maximus_ns_4/ices_turbot_north_sea_2025_benchmark/`. `manifest.csv` records retrieval URLs, UTC timestamps and SHA-256 checksums.

## Recovered model inputs and assumptions

The M9 model covers 1981–2023, ages 1–8 with age 8 as the plus group. It has one residual-catch fleet, the BTS+COAST age-structured survey (1991–2023, ages 1–7), and the BSAS survey (2019–2023, ages 1–8). Both surveys use timing 0.705. Catch-at-age is in thousands of fish; multiplying it by catch weights in kg per fish gives tonnes and closely reproduces the official 1981 total catch (4,759 t calculated versus 4,755 t published, rounded).

Annual catch weights and stock weights are supplied as kg per fish and are internally estimated with SAM GMRF weight models. The canonical input table contains 242 observed stock-weight year-age cells. The fixed female maturity vector is 0, 0.01, 0.58, 0.98, 1, 1, 1, 1. Natural mortality is fixed to the age-varying Lorenzen vector in `nm.dat`; it is an input, not an estimated M surface. The M9 configuration includes AR(1) correlation among F states by age, ties ages 7 and 8 to the same F state, and defines Fbar over ages 2–6. Full configuration keys are retained in the assumptions table.

The age-specific survey values remain on their native relative-index scales. The physical multiplier is not stated, so values are preserved as a native index scale without a guessed conversion. The final benchmark configuration includes BTS+COAST and BSAS separately and excludes Dutch commercial LPUE. Missing observation cells remain missing.

## Recovered outputs and uncertainty

The M9 object supplies fitted numbers-at-age and fishing mortality at age for 1981–2023. Age 8 is 8+, and ages 7 and 8 share a single fitted F state. Recruitment is abundance at age 1. SSB and Fbar are extracted with the `stockassessment` package table methods; Fbar is ages 2–6. Their low/high bounds are generated as exp(log estimate ± 2 standard errors) on the log scale. The log-scale standard errors for N-at-age and F-at-age are retained with their scale stated in row notes. Total abundance is derived by summing N-at-age, with uncertainty left blank because cross-age covariance was not propagated for that sum.

M is fixed, so the database records its age-specific input and does not present it as an estimated output. The 2026 summary table's low/high values are retained as published; its interval level is not stated. For 2026, the table supplies forecast SSB and recruitment but no bounds or F value.


## 2026 assessment update

[WGNSSK 2026, chapter 20](https://ndownloader.figshare.com/files/69947253), sections 20.2–20.3 and Tables 20.1–20.21, describe the annual SAM update through 2025. Landings in tonnes overlap corrected numbers in thousands at ages 1–8+. No landed numbers are reported in 1991–1997 or 1999–2002. Discards were excluded. Preserve reported zero weights and omit explicit missing cells. The catch and Q2 stock weight observations in kilograms per fish are distinct from estimated weights. SAM estimates the latter internally with Gaussian Markov random fields.

BTS+COAST ends at age 7+ and BSAS at 8+. Indices stay on their published scales. Mean sampling times and absolute survey multipliers were not verified for this update. The age-specific observations are distinct from predictions. The report gives a fixed natural mortality schedule, maturity and zero fractions before spawning.

Tables 20.13 and 20.15–16 provide total biomass and limits, N in thousands and F per year. The F states for ages 7 and 8+ coincide. Age-1 recruitment, mean F over ages 2–6 and SSB match SAG at table precision. Predictions of catch and both surveys are kept in outputs. Historical estimates stop in 2025. The SAG 2026 forecasts are unchanged. The 2026 fitted object and age-state uncertainty remain unresolved.

See the [2026 source manifest](../provenance/ices_europe_2026/sources.csv) and [independent checks](../tests/test_ices_europe_2026.R). Reviewed 1 January 2027.

# Western Baltic cod assessment history

## Current assessment: WBCod2026

The [WGBFAS 2026 report](https://literatur.thuenen.de/digbib_extern/dn071152.pdf), section 2.3, identifies the 2026 SAM update for cod in subdivisions 22–24. The assessment record uses 2025 as the terminal catch year and 2026 as the terminal estimate year. The report classifies it as category 3: because mortality is uncertain, ICES relies on relative SSB and recruitment trends and uses harvest rate instead of F for advice. The 2025 assessment remains in the database as a historical run.

### Resolving the mortality labels in both assessments

The captions of Tables 2.3.23 and 2.3.25 describe total mortality (Z). The first table's column header says Fbar. The [2025 ICES reporting script](https://github.com/ices-advice/2025_cod.27.22-24/blob/093cc29bf0e4d47b89adfb209348adc946041b3f/2025_cod.27.22-24_assessment/report_tables.R#L24) uses `faytable` for fishing mortality (F). Both native fits confirm the interpretation.

- All 405 age-specific values in the two editions of Table 2.3.25 match SAM fishing mortality within 0.0055 per year for the 2025 assessment and 0.0005 per year for 2026. The smallest difference from F + M exceeds 0.235 per year. SAIO keeps one set of native fishing states per run. The tables supply no separate Z series.
- All 83 annual estimates and both bounds in Table 2.3.23 agree with SAM Fbar at ages 3–5 to the precision of the reports. The 2025 record keeps the native estimates and limits. The 2026 record keeps the reported values and limits. No SE is inferred from the printed limits.
- Table 2.3.26 gives a harvest ratio labelled C/SSB. It can exceed one. Summing SAM catches times weights and dividing by SSB does not reproduce all reported ratios. The exact numerator and timing remain unresolved.

### WBCod2026 observations

The [native SAM fit](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/WBCod2026/run/model.RData) and report are [recorded with checksums](../provenance/ices_cod_western_baltic_2026/sources.csv). SAIO matches the year, fleet and age of each observation to the fitted data and exponentiates its log value. Blank observations stay missing.

- Catch at ages 1–7+ covers 1985–2025 in thousands of fish. Table 2.3.15 gives 198 thousand fish for 2022 age 2 and zero for 2024 age 7+. SAM uses 197 thousand and 1 thousand respectively. Four other zeros in the report are missing in SAM (age 6 in 2023–25 and age 5 in 2025). The 283 observed cells have likelihood weights of 1 through 2019 and 0.1 thereafter. The report does not explain the exact statistical interpretation of the weights.
- BITS Q1 covers ages 1–4+ in 1996–2026. BITS Q4 covers ages 0–4+ in 1999–2025. The 2025 Q4 value for 4+ is missing in SAM despite a printed zero. The report describes a 2001 start for both surveys, while the fit contains 30 finite BITS observations before 2001. The database preserves them. FEJUCS covers age 0 in 2011–2025, with 2012 missing in both sources (Tables 2.3.22a–c).
- Survey observations retain their original index scale. Timing in fractions of a year is 0.1653494 for BITS Q1, 0.8477816 for BITS Q4 and 0.85 for FEJUCS.

### WBCod2026 biological inputs

Weights use kg per fish and follow the native values within the age ranges shown in the report.

- Table 2.3.16 reports landing weights at ages 1–7+ for 1985–2025. The 2025 blank is at age 1. The six values at ages 2–7+ are 1.083, 2.265, 3.245, 4.415, 5.503 and 5.596.
- Table 2.3.17 covers discard weights at ages 1–5. The shared 1985–2014 row and individual 2015–25 rows agree with SAM. The asterisks for 2024 mark three-year averages of 1.358 at age 4 and 0.994 at age 5.
- Combined catch weights cover ages 1–7+ in 1985–2025. Stock weights cover ages 0–7+ in 1985–2026, including a final year available only in the fit. Age-7+ weights in 2024 and 2025 are blank in both Tables 2.3.18 and 2.3.19. SAM supplies zeros for these four cells and for the blank landing weight. SAIO flags these as model inputs with no corresponding reported body mass.
- Seven stock weights differ from Table 2.3.19 at ages 4–7+ in 2023 and ages 4–6 in 2024. The largest difference is 6.543 in print versus 5.352 in SAM for the 2023 plus group. The printed alternatives appear in the row notes.
- Maturity and natural mortality are fixed at each age from 0 through 7+ for all 42 years. The maturity vector includes age 0 at zero. Tables 2.3.20–21 describe narrower coverage. The database stores each constant vector once.

### WBCod2026 outputs and remaining gaps

Reported SSB, age-1 recruitment, total stock biomass and Fbar cover 1985–2026 (Table 2.3.23). Every one of the 335 printed abundance estimates in Table 2.3.24 agrees with SAM within half a thousand fish. The unreported 2026 age-0 cell is omitted. The fit supplies 210 fishing states at ages 1–4 and one shared state for ages 5–7+ each year. Age 0 has no F state. Estimates are exponentiated log states with natural-scale delta-method SEs and 95% log-Wald limits. The final year has survey information but no catch.

All three completeness fields remain partial. The assessment's treatment of early survey observations and catch weights is not fully explained. Biological records use the reported age ranges, and the database does not include the full catchability, prediction or covariance information for this run. Mortality estimates remain unreliable for advice.

## Previous detailed run: WBCod2025

The 2025 WGBFAS assessment and its native SAM files remain separately documented below. It was the latest detailed run before the 2026 update and is retained as historical source data; its observations and outputs are not combined with the 2026 report tables.

## Source selection

The WGBFAS 2025 report documents the assessment run `WBCod2025`. The report and
the linked SAM input/configuration files provide detailed observations,
biological inputs, fitted population outputs and settings. The source stock is
ICES cod in subdivisions 22–24 (`cod.27.22-24`). The selected run has catch
observations through 2024 and fitted population estimates through 2025. The
2025 age-0 population is not reported; age-1 recruitment is reported for 2025.

Sources:

- [ICES WGBFAS 2025 report, DOI 10.17895/ices.pub.29099786](https://doi.org/10.17895/ices.pub.29099786), western Baltic cod section 2.3, especially Tables 2.3.15 and 2.3.17–2.3.26.
- [ICES WKBALTCOD2 benchmark, DOI 10.17895/ices.pub.4984](https://doi.org/10.17895/ices.pub.4984).
- [ICES advice, DOI 10.17895/ices.advice.27202560](https://doi.org/10.17895/ices.advice.27202560).
- [Official ICES TAF repository](https://github.com/ices-advice/2025_cod.27.22-24), pinned locally at commit `093cc29bf0e4d47b89adfb209348adc946041b3f`.
- [SAM data and configuration for `WBCod2025`](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/WBCod2025/), cached locally with the fitted object returned by `stockassessment::fitfromweb("WBCod2025")`.

The report identifies the assessment as uncertain because mortality data are
incomplete. It states that indices are used for SSB and recruitment and that
harvest rate is used instead of F for advice. The fitted SAM object still
contains its estimated F surface; it is retained as a model output but must not
be read as an equally reliable advice quantity.

## Inputs and settings

The fitted SAM object covers 1985–2025 and ages 0–7. Total catch-at-age covers
1985–2024, ages 1–7+, in thousand fish; the source model omits unavailable
catch-age cells. The observation likelihood weight is 1 through 2019 and 0.1
for catch observations in 2020–2024. The public report does not explain this
weight change, so the native weight values are preserved without converting
them to an assumed SD or precision multiplier.

The three survey series are BITS Q4 (ages 0–4+, 1999–2024), BITS Q1 (ages
1–4+, 1996–2025) and FEJUCS pound net (age 0, 2011–2024; 2012 is missing). The report describes the BITS observations as CPUE indices. It does not give a
physical scale multiplier, so native SAM index units are retained. The fitted
sampling times are 0.8477816, 0.1653494 and 0.85, respectively. BITS Q1 has
correlated age residuals in the SAM configuration.

Natural mortality is fixed at 1985–2024 values from Table 2.3.21: ages 0–7+
are 1.318, 0.598, 0.411, 0.324, 0.274, 0.241, 0.218 and 0.201 per year.
The SAM input surface also supplies 2025 values. Stock, catch, landings and
discard weights, maturity, landings fractions and pre-spawning F/M fractions
are extracted from the native fit data and retained without interpolation.
The seven stock weights in 2023–24 that differ from the printed table for this run follow the native inputs, as they do for 2026. Three age-specific catch zeros in print are missing in the fitted object and omitted in this historical record. The report defines SSB at the start of the year. Pre-spawning F and M fractions
are zero. Maturity is a fixed ogive in the model, documented in Table 2.3.20.

SAM uses an age-1 recruitment state, an age-0 to age-7 population surface,
age-specific log-F states with ages 5–7 sharing one state, and a shared F
process variance. The SAM configuration has no F residual correlation. The
N-process variance is separate for age 0 and ages 1–7. Catch observation
variance is separate for age 1 versus ages 2–7. BITS Q4 and Q1 have the
survey-age variance-sharing groups in the model configuration; Q1 age residuals
are correlated. Catchability is estimated by survey and age where the SAM
configuration includes a parameter.

## Outputs and checks

The canonical outputs retain native SAM N-at-age, the fitted F states,
recruitment at age 1, SSB, total stock biomass, Fbar for ages 3–5, catch/index
predictions and q where available. Conditional random-effect uncertainty for
N-at-age and F is stored as natural-scale delta-method SEs with 95% log-Wald
intervals; the source report does not publish these age-specific intervals.
Table 2.3.25 repeats the F states as explained above. The published harvest
ratio from Table 2.3.26 is retained separately. Conditional age-1 abundance
limits differ from the marginal limits reported for recruitment. Total abundance is derived from N-at-age, with uncertainty left
blank.

The cached SAM fit converges with optimizer code 0, positive-definite Hessian,
and maximum absolute fixed-effect gradient below `4e-12`. Its 2024–2025 age-1
recruitment, SSB, Fbar and TSB reproduce the rounded values in Table 2.3.23.
The fitted object includes a 2025 age-0 state that is not reported in Table
2.3.24; that unavailable table cell is not imported as a source estimate.

The source PDF, extracted text, raw `.dat` inputs, configuration, selected TAF
revision and fitted SAM object are cached under the gitignored
`source_cache/ck_ices_wgbfas_morhua_bs/ices_cod_western_baltic_2025/` directory. The local manifest
records retrieval dates, checksums and source URLs.

# Atlantic croaker, southern stock

## `asmfc_atlantic_croaker_south_2026`

The [ASMFC species page](https://asmfc.org/species/atlantic-croaker/) and
[English benchmark](https://asmfc.org/wp-content/uploads/2026/12/AtlanticCroakerBenchmarkStockAssmt_PeerReviewReport_Nov2026_1.pdf)
describe a southern stock from south of Carteret County, North Carolina,
near Cape Lookout through Florida. It has its own Stock Synthesis 3.30.24.1
base run and reference points. The Sciaenids Management Board approved the
assessment on 9 November 2026. Section B, sections 2.1, 6 and 8 identify
the 1990-2024 assessment period and the 2021-2023 status window. The
historical RAM ATLCROAKMATLC unit has a different boundary.

The [shared manifest](../provenance/shared/asmfc_atlantic_croaker_2026/sources.csv)
identifies the benchmark in `source_cache/shared/asmfc_atlantic_croaker_2026/`.
Run `Rscript data-raw/scripts/asmfc_atlantic_croaker_south/import_asmfc_atlantic_croaker_south_2026.R`
from the repository root to check the file and prepare the records. The
ASMFC listing, report and public repository searches identified no native
SS base-run files or fitted objects on 31 December 2026.

## Recoverable inputs

- Tables 17-18 preserve commercial landings in pounds by NC-GA and Florida
  with additional southern NC scrap in tonnes from 1994. Tables 29-30 give
  the same regional split for recreational harvest and all releases in
  millions of fish. MRIP proportional errors are divided by 100, before
  SS weighting. The model assumes 15% mortality among releases.
- Table 28 provides shrimp discards in millions of fish. Bold entries
  identify hindcasts through 2007 and observer-only values from 2008.
  These precede the 95% mortality assumption. The shrimp fleet selects
  only age 0.
- Aggregate SEAMAP fall and summer indices have no 2020 sample. Summer
  ends in 2022 per section 5.1.6.4 and Figure 166, despite the longer
  heading in Table 38. Georgia and South Carolina surveys track age 0.
  Section 5.1.7, Table 39 and Figure 167 agree on SC observations in
  2011-2024 except 2020. Table 48 lists 1987-1993 and assigns April 1,
  earlier than the sampling months described in section 5.1.7. The importer
  preserves the model timing with that qualification. SC standard errors
  are in index units. For Tables 37, 38 and 40 the SE scale is unclear.
  Their printed values stay in notes without assuming a log transformation.
- Growth is estimated, with fixed length-weight and female maturity curves,
  and fixed age-2 M. Florida commercial selectivity mirrors the recreational
  fishery. NC-GA commercial selectivity changes in 2004. Table 59 labels
  log q values fixed while section 6.1.4 describes closed-form estimation.
  Conditional ages in the SEAMAP surveys, length compositions, exact SS
  weights and detailed biological schedules remain unresolved.

## Outputs and checks

The age labels 0-5 in Table 61 and the initial age-5 parameter in Table 56
conflict with the 4+ group in Table 44 and section 6.1. Preserve all six
columns in thousands of fish. Their 2020 sum matches the 1.72 billion peak
reported in section 6.2.2.1. Do not pool or infer a terminal group.
Table 62 gives female SSB in tonnes, with three-year ratios matching the
7,031.70 t threshold within rounding. Section 6.2.2.1, Figures 189-190 and
the age range in Table 63 identify its F and SPR series as southern despite
the caption saying northern. Preserve asymptotic limits outside the unit
interval as published. Tables 57-58 report fleet F before selectivity.
F at age and full covariance are unavailable. All completeness fields are partial.

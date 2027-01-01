# Atlantic croaker, northern stock

## `asmfc_atlantic_croaker_north_2026`

The [ASMFC species page](https://asmfc.org/species/atlantic-croaker/) and
[English benchmark](https://asmfc.org/wp-content/uploads/2026/12/AtlanticCroakerBenchmarkStockAssmt_PeerReviewReport_Nov2026_1.pdf)
identify two separately assessed stocks. The Sciaenids Management Board
approved the results on 9 November 2026. The northern assessment covers
New Jersey through Carteret County, North Carolina, near Cape Lookout.
RAM's earlier Mid-Atlantic record ATLCROAKMATLC provided a lead only.
Section B, sections 2.1, 6 and 8 identify this as the northern Stock Synthesis
3.30.24.1 base run. The model spans 1990-2024. Status uses 2021-2023.

The [source manifest](../provenance/shared/asmfc_atlantic_croaker_2026/sources.csv)
covers the single PDF in `source_cache/shared/asmfc_atlantic_croaker_2026/`.
Run `Rscript data-raw/scripts/asmfc_atlantic_croaker_north/import_asmfc_atlantic_croaker_north_2026.R`
from the repository root to verify the file and prepare the records.
The ASMFC listing, assessment references and searches for SS files in public
repositories identified the SS software but no complete production data,
control or Report.sso files on 31 December 2026.

## Recoverable inputs

- Tables 17, 18 and 23 preserve commercial market landings in pounds,
  additional Virginia and northern NC scrap in tonnes from 1994 and
  Mid-Atlantic observed-gear discard estimates in pounds through 2023.
  Gill nets and trawls remain distinct components under the same commercial
  fleet. Missing estimates stay blank. SS groups the components for fitting.
- Tables 29-30 give MRIP harvest and all releases in millions of fish.
  Their proportional errors are divided by 100 for the CV fields, before
  model weighting. SS counts harvest and 15% of releases as dead removals.
  Table 27 uses the bold hindcast through 2007 and observer-only discard
  estimates from 2008. The shrimp bycatch fleet selects age 0 only, with
  95% discard mortality. The raw observations have no mortality adjustment.
- Tables 33-36 give indices and survey uncertainty before model weighting.
  The NEFSC fall series omits 2017 and 2020. Its log catchability varies as
  a random walk. NEAMAP and ChesMMAP provide aggregate indices with log
  SEs. NC P195 tracks age 0 in June. Survey months in Table 46 are represented
  by midpoints because exact days were unavailable.
- VIMS tracks age 0. Figure 130 on printed page 270 shows the observations
  as open circles on the SS log scale. The importer records their positions,
  interpolates between labelled ticks and exponentiates without rescaling.
  Reading uncertainty of about two pixels corresponds to 0.03 log units.
  The plot's error bars are separate from this reading error. Figure 101
  independently confirms the 1996 low, 2012 peak and 2024 rebound on the
  original survey scale.
- Female maturity and weight are functions of length. Growth changes in
  2012. Table 49 provides the more precise fixed coefficients, while Table 6
  establishes kg and cm. Only age-2 M is fixed. Other ages depend on growth.
  Annual length frequencies, full conditional age samples and final SS
  weighting, q profiling and bias adjustment settings remain incomplete.

## Outputs and checks

Tables 49-55 give model parameters, recruitment deviations, bycatch F,
annual abundances by age 0-10+, recruitment, female SSB and SPR.
Abundance is in thousands of fish at the beginning of each year. Printed
age sums match the annual total within two thousand fish. Three-year SSB
ratios agree with the stated 32,104 t threshold within rounding.

The annual upper SSB limits in Table 54 exceed each estimate by just 1-2 t.
They are retained as printed with a warning. Table 55 calls its F column
three-year relative F, but its values track annual summary F in Figure 154.
The age basis remains ambiguous. The importer preserves summary F without
assigning a specific age group or calculating a status ratio from it.
Total F by age, full uncertainty and exact biological schedules are unresolved.
All three completeness fields are partial.

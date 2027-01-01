# Weakfish on the US Atlantic coast

## asmfc_weakfish_atlantic_2019

[ASMFC's stock status](https://asmfc.org/stock-assessment/weakfish/) identifies one
stock from Massachusetts to Florida and retains the
[October 2019 update](https://asmfc.org/wp-content/uploads/2025/01/Oct_2019WeakfishAssessmentUpdate.pdf)
through 2017. The [August 2025 update](https://asmfc.org/wp-content/uploads/2025/08/WeakfishAssessmentUpdate_August2025.pdf)
was rejected for management because its natural mortality bound could bias
recent estimates. It confirms that the same bound applied in 2019. No 2025
observations or estimates are included. Both reports and the
[2016 benchmark](https://asmfc.org/wp-content/uploads/2025/01/2016WeakfishStockAssessment_PeerReviewReport_May2016.pdf)
are in English. The RAM identifier WEAKFISHATLC is a search lead. No
Charbonneau–Keith match was found.

### Model and source choice

The 2019 report selects Bayesian statistical catch-at-age model M4 with the
calibrated MRIP estimates (data scenario S1, Tables 11–13). It models 1982–2017,
ages 1–6+, two fishing fleets and one coastwide population with local variation
in abundance available to surveys. Recruitment at age 1 is estimated annually.
The [source files](../provenance/asmfc_weakfish_atlantic_2019/sources.csv)
include the benchmark for equation 4, priors and index weighting. No 2019
model object or input files were located in the Commission's assessment
materials or public repository search. The 2019 report refers to a diagnostics
appendix, but the downloaded PDF ends at Figure 50.

### What is available

- Table 1 gives commercial and recreational landings and dead discards in
  metric tons. Commercial discards carry 100% mortality. The recreational
  column already applies 10% mortality to live releases. Retain these as
  components of removals. Section 2.3 says 391 tons landed in 2017, whereas
  Table 1 gives 279.4 tons landed and 385.2 tons removed including discards.
  The four tabulated values are preserved separately.
- Table 9 gives seven fishery-independent age-1+ indices and MRIP harvest
  per trip. Its NC P915 heading corresponds to the independent gill-net survey
  (PSIGNS, section 2.5.1, Figure 6). NC P195 is a different survey in Table 10.
  The NEFSC series stops in 2008. NEAMAP starts in 2007. Keep both in their
  overlap. Table 10 supplies seven individual young-of-year indices. The CT
  series omits 2010 and ends in 2014. Section 2.5.15 excludes the composite
  from the base run. Sampling windows are recorded in assumptions. Equation 4
  does not establish within-year sampling fractions.
- Figure 23, page 59, provides age-1 indices for all eight Table 9 series.
  The importer uses the original 1980–2020 axis and the log10 scale from
  −4 to 3. Seven solid paths give annual vertices directly. For the dashed
  ChesMMAP path, straight dash segments locate the line at each annual tick.
  Retain three significant figures for solid paths and two for ChesMMAP.
  All 192 readings fit within the corresponding published age-1+ totals
  allowing for table rounding. The 2003 NEFSC, 1994 NJ and 2004 ChesMMAP
  peaks agree with the independent age panels in Figures 19, 15 and 12.
  These values are components of the aggregate indices. The benchmark
  used ages 3–6+ for its recreational index. The 2019 plot shows MRIP age 1,
  but its inclusion in the likelihood cannot be verified.
- Tables 14–17 give full fishing mortality by fleet, maximum total F over
  ages, M common to all ages, Z, abundance at age, total numbers and SSB.
  Keep age-1 abundance as recruitment, in millions of fish. A printed zero
  at age 6+ can represent rounding. Preserve the tabulated total as well.
  The 2017 sum of fleet full F is 0.59 while the reported maximum total
  F is 0.62. Preserve each estimate. Published Z agrees with maximum total
  F plus M to 0.01 per year throughout. The SSB and mortality thresholds
  and targets come from the 2019 columns of Tables 18–19.
- The lower-right M4 panels of Figures 24–26 give selectivity and full fleet
  F. Figure 28 gives M on the right. Read the original solid vector coordinates
  and the centre lines of the dashes for 95% credible limits, to 0.01.
  All 108 annual posterior means for F and M reproduce the tables at that
  precision. The importer uses the tables for those means. The total-abundance
  mean in Figure 29 differs from Table 16 (about 54.29 vs 54.86 million in
  1982). Leave abundance uncertainty blank rather than combining summaries
  with unresolved definitions.

### Remaining gaps

The age-specific catch and older survey observations appear as overlapping
raster bubbles. In Figure 5 many catches occupy only a few pixels against
a legend of 5 and 10 million fish. No defensible full series was recoverable.
The benchmark weight table ends in 2014 and is not confirmed for the update.
Section 1 gives a literature range for age-1 maturity. It does not establish
a fixed schedule or the sex and timing conventions of SSB. Full M4
configuration, age masks, F at age and complete posterior intervals remain
unavailable. All three completeness fields are partial.

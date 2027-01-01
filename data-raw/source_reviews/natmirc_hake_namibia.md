# Namibian hake

**Stock** `natmirc_hake_namibia` covers *Merluccius capensis* and *M. paradoxus*
assessed together in Namibian waters. The 2019 NatMIRC entry for HAKESPPSAF in
[RAM v4.61](https://zenodo.org/records/7814638) identifies the unit. The input and
output values come directly from the assessment authors' files.

## 2025 update · natmirc_hake_namibia_2025

[Kathena and Ianelli (2025)](https://github.com/jimianelli/NamibianHake/blob/9e5fdfc86165d6fb1e526ae567b269dc93c5d753/vignettes/01-Namibian_hake_model_2025.qmd)
label m25 the 2025 base case. Their [2026 update](https://github.com/jimianelli/NamibianHake/blob/add251bb532de9074a6f88fdc4219e545efd34e9/reports/02-Namibian_hake_model_2026.qmd)
calls it the accepted configuration. The later report leaves the management
decision open. We could verify the assessment baseline and calculations for
TAC options, but could not confirm which option or run informed final advice.
The flag `is_applied` is conservatively FALSE for this reason. No 2026 update
or sensitivity values were substituted.

Use [the original m25 controls](https://github.com/jimianelli/NamibianHake/blob/9e5fdfc86165d6fb1e526ae567b269dc93c5d753/mods/m25/nh.dat)
with the matching 2025 data, ADMB template and results in the
[source manifest](../provenance/natmirc_hake_namibia_2025/sources.csv).
The 2026 bridge retains identical input data and controls. Its rerun reproduces
annual SSB, recruitment and their bounds exactly at reported precision. The
BMSY ratios differ, including 0.520910 versus the original 0.521226 in 2025.
SAIO uses the original values throughout.

### Observations

- Combined fishery catch spans 1964–2025 in thousands of tonnes. The 2025
  value of 140.001 is the model input. Its status as a final landed total is
  unconfirmed. The model removes catch at midyear.
- The 1968–1988 commercial age entries are relative frequencies on an
  unverified expansion scale. They enter the model after normalization.
  The 1997–2024 entries are number proportions. The raw 2024 sum is about
  1.002. SAIO preserves the supplied cells, including zeros in observed
  compositions, and excludes all-zero placeholder years.
- Both survey series supply biomass in thousands of tonnes, CVs and number
  proportions. Survey 1 covers 1990–2025 at the start of the year. Survey 2
  covers 1990 and 1992–1996 at midyear. These are model timings. The Survey 1
  biomass prediction starts at age 1, while the age observations include age 0.
- The source records ages 0–8+ but pools observed ages into 2–7 for the
  fishery and 1–7 for the surveys, with both ends grouped. In the 2025 template
  `Calc_CAAS_Likelihood` the loop for **predicted** upper survey ages tests
  `Age < APlus` starting at age 8 with APlus 7. Predicted age 8 is therefore
  excluded before normalization. The observed upper pool includes age 8.
  The sample-size field of 50 is inactive in the profiled likelihood.
- CPUE series 1–5 contribute on separate native scales. The sixth CPUE
  series and seal-scat data have zero likelihood weight. The scat header
  mentions one-year-olds, while the prediction uses age 0.

### Biology, outputs and gaps

The first-year schedule reproduces spawning biomass to rounding from age-0
recruitment, equilibrium survival, the age-8 plus group, maturity and
start-year weights over ages 1–8+. Fixed natural mortality follows
`Specify_M` with Minf 0.35606928. Midyear weights determine vulnerable biomass
for removals. The product of billions of fish and grams per fish gives
thousands of tonnes. The 2025 SSB is 490.867 thousand tonnes and recruitment
is 12.6874 billion age-0 fish.

The 2025 CSV gives multiplicative bounds for annual SSB and recruitment
using two log-scale standard deviations. Terminal summary intervals use
1.96 standard errors on the reported scale. Annual depletion divides
corresponding SSB limits by the 1964 limits. The resulting bounds can invert,
so SAIO retains annual depletion points only. `Cur_90` uses total biomass
relative to 1990, whereas `Cur_B0` uses spawning biomass. No numerical
N-at-age or F-at-age matrices or joint covariance were located. The
management procedure, projections and economic inputs remain outside
this extraction.

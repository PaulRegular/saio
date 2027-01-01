# Northern Southeast Inside sablefish

## Alaska, 2026

The [July 2026 ADF&G assessment](https://www.adfg.alaska.gov/FedAidPDFs/RIR.1J.2026.13.pdf)
and [annual decision](https://www.adfg.alaska.gov/static/applications/dcfnewsrelease/1775583048.pdf)
cover state-managed inside waters. The federal Alaska model informs some inputs.
These assessments serve different fisheries. Shared recruitment or movement could
make their biological trajectories dependent.

The agency [output note](https://github.com/commfish/seak_sablefish/blob/3f8d701064209d41d25b4d091172283bf302a93e/2026/output/tmb/README)
identifies the `v23_3f_3s_2016_FINAL_2026_Model.RDS` fit. Read its stored data and
reports directly. ADF&G later found that the 2024 longline survey ages were counted
three times. The applied sample count of 2,382 becomes 794 in the separate
`2016_2024_fixed_FINAL` fit. The age proportions are identical. The effective
sample sizes, weights, maturity, retention and sex ratios also differ across files.
The generic imperial time series gives projected total biomass of 69.903 million lb,
matching the later calculation. The applied object gives 69.556 million lb and
28.216 million lb female spawning biomass, matching Table 1. Preserve the original
fit throughout. Do not combine the corrected series with the original inputs.

## Data and checks

The model covers 1975–2025, ages 2–31+, with equal recruitment by sex.
Landings enter in tonnes. Fishery CPUE is retained pounds per hook and longline
survey CPUE is fish per hook. The mark–recapture series measures exploitable
abundance in millions of fish. The stored timing fractions apply to model
predictions. Fishery and survey ages pool sexes. Their length samples retain
sex and 2 cm fork-length bins with terminal bin 99+. The raw sample sizes
and tuned likelihood sample sizes have separate roles. The native age-error
matrix has rounded rows summing to 0.997–1.002. The assumptions retain the
original rows in observed-age order without renormalizing them.

The stored F array equals fully selected F times selectivity. For every
year, age and sex, multiplying by retention plus 16% of the released
fraction gives the fishing component of Z in Equation 8. The two rates
are recorded separately. The archived array uses the encounter convention
even though the repository's current C++ file applies release mortality
inside F. Annual survival and spawning biomass computed from the mortality
rate reproduce the stored arrays. SSB uses female survey weights and
maturity with survival to February (2/12). Total biomass uses both sexes at
7/12. The final state for 2026 is a projection. Recruitment SEs come directly
from the fit on the natural scale.

All eight observation likelihoods agree with Table 8 to its reported
precision. The stored recruitment term is 24.96 and the objective is
2,075.61, versus 17.3 and 2,068.0 in Table 8. Keep the discrepancy open.
Mark–recapture uncertainty refers to the settings in the stored model.

The report on PDF p. 22 describes 3.01 million fish in 2020 and 3.14 million
in 2022. The fitted object's observed series and the agency input
`abd_indices_2025.csv` agree at 3.069243 and 3.925208 million respectively.
Use these observations. In `scaa_mod_v23.cpp`, mark–recapture catchability
multiplies predicted exploitable numbers divided by one million. It does
not rescale the observations. The cause of the narrative difference is
unresolved.
No raw recaptures, age–length transition keys, full penalty configuration,
or joint state uncertainty have been transcribed. The remaining data and
annual results are partial. See the [file manifest](../provenance/adfg_sablefish_nsei_2026/sources.csv).

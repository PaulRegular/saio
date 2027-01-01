# British Columbia Pacific ocean perch

## Additional run-specific inputs and outputs, checked 2027-01-01

The [reader](../scripts/dfo_pop_bc/bc_pop_native_additions.R) recovers
122 input cells and 36 posterior summaries for dfo_pop_bc_2023. It is
called from the original importer. The [English report](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41282565.pdf)
and archived 21.01 files remain the source. All statuses remain partial.

- The native data include six age-error definitions. All 103 commercial
  and 40 survey samples use key 3. The supplied means (0.5 through 60.5)
  and smoothed SDs describe true ages 0 through 60+. They are shared
  across sexes and areas. Survey biomass indices have no age key.
- Table F.5 on printed p. 228 supplies nine coastwide quantities, including
  unfished biomass, status ratios, exploitation in 2023 and equilibrium
  reference points. The three archived regional CSVs supply nine additional
  values each with the same median and 90% interval convention. The reporting
  script defines Fprev as minus log of one minus the exploitation fraction.
  No instantaneous F at age can be inferred. The 2024 reference year
  identifies the assessment boundary. There is no summing of marginal
  quantiles. All values preserve the report's biomass terminology with
  the previously documented definition issue.
- The Figure F.30 lower panel gives about 0.0295 at the printed year 2023.
  Table F.5 instead gives 0.02749 (0.01892 to 0.03813), closer to the
  next plotted box. No annual curve is added or shifted. The table supplies
  the retained 2023 exploitation rate.
- A new [complete inventory](https://github.com/pbs-software/pbs-synth/tree/85639c2f124265aaddb198c17f2978c24f512d2e/models/input/2023/POP/CST/Base/R21v3/21.01)
  again found only the four native inputs in the production folder. The
  gftrends regional 3CD and 5DE 2024 medians of 14,121 and 14,496.9 t differ
  slightly from the native 14,105.05 and 14,491.2 t. The existing 5ABC archive
  still ends in 2017. The native regional tables take precedence.
  Complete paired draws, historical N and F at age and a verified spawning
  definition remain unavailable.

See the [source tests](../tests/test_bc_groundfish_research.R) and
[manifest](../provenance/dfo_pop_bc/sources.csv). The latter references
source_cache/dfo_pop_bc/dfo_pop_bc_2023.

## Production source

**Source coverage for `dfo_pop_bc_2023` (2026-12-23) remains partial.**
The report provides historical coastwide spawning biomass and recruitment
in figures. Annual numbers and fishing mortality at age and a complete set
of regional posterior draws remain unavailable.

The detailed 2023 assessment was published as
[Research Document 2025/004](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41282565.pdf).
This Canadian-managed assessment is a documented catalogue exception, not
three new stock cases. The production coastwide run is **R21v3 / 21.01**,
Stock Synthesis 3.30.20, with 2,000 retained posterior draws. The
[public production directory](https://github.com/pbs-software/pbs-synth/tree/16f1d4368ad7d3e854219ca1c2d9d6353252c861/models/input/2023/POP/CST/Base/R21v3/21.01)
contains inputs, rather than those fitted draws. The report and
native files are cached under `source_cache/dfo_pop_bc/dfo_pop_bc_2023/`; the pbs-synth
revision is `16f1d4368ad7d3e854219ca1c2d9d6353252c861`.
Use the validated 310-page Waves PDF. Two earlier DFO/publications downloads
were HTML responses despite their PDF filenames and are not assessment evidence.

Preserve areas **5ABC, 3CD and 5DE**, with no movement between them, female/male
states, three trawl catches and six survey series. Historical years are
1935–2023 and ages 0–60+; original observed age bins are 1–60+. The 2023 catch
input repeats 2022 provisionally. It is not a final 2023 observed landing.

## Inputs and fixed biology

Native catches and survey indices are tonnes. Joint-sex age compositions are
number proportions: female and male cells sum jointly to one. Original supplied
N, partition, age-error keys and sample years are retained. Francis multipliers
are 2.7923, 3.1274, 2.8821, 0.5744, 1.0766, 1.2071, 0.7348 and 0.4874 for
fleets 1–8. These are not raw otolith counts. Native survey month 6 is time
5/12, not 0.5. All length-selectivity patterns are zero; age selectivity has
double-normal and linked shapes with sex/area differences.

Growth, length CV and weight–length parameters are **fixed**, regardless of
the generic control-file header saying growth is estimated. No empirical
weight matrix was supplied. Recover beginning/midyear population weights by
evaluating these original fixed relationships with the matching official
SS3 3.30.20 release, `-maxfn 0 -nohess -nox`. The small source-only recovery
script records provenance and checksums. The resulting SS parameter file
retains initial values; no fitted population states are used. Integrating the
length distribution avoids substituting weight at mean length for mean weight.
Weights are time-invariant, distinct by sex/timing. All-fleet midyear weights
are identical because there is no length selectivity. Only these fixed biology
calculations are imported; the generated N, F, M, objective and SSB are **not
official estimates**.

The original female maturity vector is zero at ages 0–4, then 0.118685573,
0.174868158, 0.247826408, 0.337837982, 0.442989478, 0.558730517,
0.677852837, 0.791029151, 0.88791952, 0.95869125, 0.995652911, then one.
Female and male M are estimated constants shared across areas, with normal
prior mean 0.06, SD 0.018 and bounds 0.02–0.2. Recruitment uses estimated
Beverton–Holt steepness, fixed log SD **0.9**, annual deviations/bias adjustment
and time-varying allocation among the three areas.

## Official outputs and unresolved definition

Table F.4 gives female M median 0.05229 (0.04365–0.06146) and male M 0.05939
(0.05050–0.06902). These are **90% credible limits**, not SEs or 95% intervals.
Table F.5 reports January 2024 female spawning biomass 61,965 t with 90%
limits 44,390–90,825 t. Native subarea CSV medians and limits are retained
separately; marginal component medians/limits are not summed into coastwide
quantiles. January 2024 is a projection boundary, not historical 2023.

A definition issue needs confirmation from final native posterior files or
the assessment authors. The public R21v3 control specifies fecundity option 2
with coefficients 1/0 and first mature age 9.49256964. Matching SS3 reads the
latter as integer 9. In `framework/SS_biofxn.tpl`, option 2 uses length
raised to the power zero, multiplied by one. In the fixed evaluation,
`echoinput.sso` shows zero reproductive weight through age 8 and the
female maturity proportions from age 9 onward. The native report code
(`framework/SS_write_report.tpl`) distinguishes `SpawnBio` (`SSB_yr`) from
`mature_bio` (`SSB_B_yr`). The public reporting code also handles
`SpawnBio`, while the paper tables label B in tonnes. SAIO preserves
the published labels. The exact posterior series used for those figures
remains unresolved.

## Historical coastwide outputs

The [figure reader](../scripts/dfo_pop_bc/bc_pop_historical_outputs.R)
uses the upper panels of Figures F.30 and F.31 (printed pp. 234–235,
PDF pp. 241–242). Both show the coastwide base run. The historical series are
female spawning biomass in tonnes for 1935–2023 and age-0 recruitment in
thousands of fish for 1935–2023 except 1972–1975. Overlapping box edges
obscure the recruitment medians in those four years. No values were
interpolated. Figure 5 identifies 2015–2023 as the late recruitment period.
The red forecast boxes are excluded. The lower panel of Figure F.30 shows
exploitation rates, which cannot supply annual instantaneous F at age.

The reader verifies the PDF checksum and reads both embedded 3,200 × 2,400
pixel images at native resolution. It calibrates years and values from
the axis ticks and measures the median bar and the ends of the whiskers
(5th and 95th percentiles). A pixel corresponds to about 103 t or 285,000
fish. Values are rounded to 100 t or 100,000 fish. The stroke width and
pixel resolution limit precision, especially for small cohorts. These
limits on reading the graph are separate from posterior uncertainty.

The 1935 spawning biomass median (106,053 t) and 1952 recruitment median
(401 million fish) come from the text on printed p. 226. The intervals
for these two estimates come from the figures. Table F.5 separately
reports 106,054 t at unfished equilibrium. The figure reader checks the
two text medians and the 2024 Table F.5 biomass median and limits within
about two pixels before omitting the 2024 box. The [source test](../tests/test_bc_pop_source.R)
also checks selected historical medians against the coastwide panels of
Figures 5 and 6 (printed pp. 20–21).

### Search for numerical trajectories

Rechecked the complete, non-truncated repository inventory at the same
`16f1d4368ad7d3e854219ca1c2d9d6353252c861` revision: 1,447 entries and 196
files under the 2023 POP paths. Only the master branch exists; there are no
tags or releases. The matching production directory contains inputs, while
the reporting material contains scripts and terminal/reference-point summaries.
No matching fitted `Report.sso`, parameter/posterior file, R object or numerical
historical N/F/recruitment/SSB table was recovered. The cached research report's
Appendix F presents historical trajectories graphically; its parameter and
reference-point tables do not provide those annual series.

Also searched the complete inventories of `pbs-assess/pacea`,
`pbs-software/pbs-data` and `pbs-software/pbs-tools`. The POP datasets in
PBSdata are biological age/maturity observations. PBStools' `pop.rep` is a
legacy example with a different age/year structure, not this SS3 production
assessment. Neither is a substitute for the 2023 fitted outputs. Inventories,
branch/release responses and supporting files are cached in
`source_cache/dfo_pop_bc/dfo_pop_bc_2023/output_search/`, with URLs, revisions, retrieval dates
and checksums in the existing manifest.

If matching posterior summaries become available, use them to check and
replace the approximate figure readings. The native spawning-output
definition still needs confirmation. No correspondence was sent.

### Regional biomass coverage

The [gftrends repository](https://github.com/pbs-assess/gftrends/tree/7f1c59b8cc3895a3477204ac16da6cf15e2466c6)
provides regional POP biomass posterior objects. The 3CD and 5DE files each
contain 1,965 draws for 1935–2024. Their processing code identifies exports
from the 2023 SS3 assessment, so this is a meaningful recovery of historical
output beyond the original production-directory search. The 5ABC object,
however, contains 1,000 draws for 1940–2017, despite metadata naming the newer
assessment. It must not be combined with the other areas as the 2023 result.

The files, processing code and revisions are cached with the
[BC petrale preflight](dfo_petrale_bc.md). The coastwide estimates above
come directly from the report and require no pooling of regional draws.

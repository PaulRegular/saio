# North Sea horse mackerel (ICES hom.27.4bc7d)

Reviewed 2027-01-01. The stock covers divisions 4.b, 4.c and 7.d. It is
distinct from Division 9.a and from the unit including 3.a in the
[2024 benchmark](https://doi.org/10.17895/ices.pub.25002482.v2). That benchmark
explains use of western biological schedules and construction of a joint survey
SSB index from biomass and maturity at length. Its numerical tables stay
outside both production runs.

## Current assessment, 2026

The [English WGWIDE chapter 6](https://ndownloader.figshare.com/files/69495975)
selects SAM run (b) in section 6.6.2. The [production scripts](https://github.com/ices-advice/2026_hom.27.4bc7d/tree/cdf17a5fae2933feffa0f94146ecb1e8327132b0)
give natural mortality and maturity at ages 0 to 15+, the PFA commercial index
and the revised variance groups. SAM drops age 0 and forms 14+. F is shared
from age 11. Catch weights supply stock weights. One quarter of annual F and M
acts before spawning. The joint NS-IBTS Q3 and FR-CGFS Q4 survey represents
SSB. PFA represents exploitable biomass at 1/12 of the year. Neither series
resolves age. PFA runs from 2017 to 2024 with an explicit missing value in
2025, when there was no directed fishery.

Both the chapter and the [full report](https://ndownloader.figshare.com/files/69495984)
omit the numerical catch, weight and joint survey tables after Table 6.3.3.
Coverage is particularly uncertain in 2025, with 4% of bycatch sampled and
age 8 absent. [Advice](https://asd.ices.dk/viewAdvice/7227) and
[SAG 25921](https://sag.ices.dk/SAG_API/StockXmlDownload/25921) cover
2002 to 2025. SAIO records landings and discards in tonnes, age-1 recruitment
in thousands, SSB in tonnes and Fbar at ages 2 to 8 with 95% limits. The
2026 forecast is excluded. N and F at age remain unavailable.

## Separate 2025 assessment

The [2025 chapter](https://ndownloader.figshare.com/files/58569667),
[TAF](https://github.com/ices-advice/2025_hom.27.4bc7d/tree/634ee15d9127bd2ab27b82891134a6097d92f85d)
and [SAG 21136](https://sag.ices.dk/SAG_API/StockXmlDownload/21136)
describe the same geographic unit under the earlier SAM configuration.
The tables and SAG include 2024 even where narrative refers to 2023.
The two runs give different 2024 estimates and are stored separately.

- Table 6.4.1 reports millions of fish at ages 0 to 15+. Table 6.4.2 uses
  thousands for a separate area summary. Multiplying the age matrix by
  Table 6.4.3 weights in kg and by 1000 gives annual tonnes within 2.1%
  of landings plus discards. The residual is unresolved. All 25 missing cells
  and 12 printed zeros remain distinct. The age-grid flag includes missing
  age 15+ in 2012. SAM drops exact zero catches. Rounding prevents identifying
  all exclusions from the printed matrix.
- The script gives age-2 maturity of 0.356599205 versus 0.2479167 in Table
  6.4.7 and 2017 PFA of 494.2 versus 494.4 in Table 6.5.1. SAIO uses the
  production literals. Table 6.5.1 supplies the joint SSB index and its 95%
  limits in tonnes. Table 6.7.1 reverses the headings for catchability bounds.
  The two bounds are stored in ascending order. The SD scale is unresolved.
- The official annual series match Table 6.7.2 to rounding. The published
  tables give no complete annual N or F matrices or survey age compositions.

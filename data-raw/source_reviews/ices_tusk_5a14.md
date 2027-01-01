# Tusk in ICES Division 5.a and Subarea 14 (`usk.27.5a14`)

SAIO stock `ices_tusk_5a14`, assessment `ices_tusk_5a14_2026`.
Reviewed 2027-01-01.

## Combined assessment

The [English 2026 ICES advice](https://ndownloader.figshare.com/files/65495892)
and [MFRI technical report](https://www.hafogvatn.is/static/extras/images/08_usk_2026_1_techreport_en.html)
cover Iceland and East Greenland as one stock. The 2026 production model
uses SAM. Historical outputs span 1979–2025. The 2026 estimates are forecasts.
The stock qualifies for age-structured curation with partial coverage in
all three status fields.

The October 2026 screen left eligibility unresolved because it could not
establish how East Greenland entered the assessment. Page 2 of the ICES advice
identifies the different contributions. Division 5.a supplies the catch-at-age
and survey information. Subarea 14 supplies landed tonnes. Table 5 lists
international landings, commercial ages, lengths and weights, three Icelandic
surveys, the biological inputs and natural mortality. These statements support
the regional input records. No Icelandic ages, indices or weights were
assigned to East Greenland.

## Regional catch data

Tables 8 and 9 give calendar-year landings by country. The 94 records preserve
the two published regional totals in tonnes for 1979–2025, the years of the
assessment summary. The 2025 totals are preliminary. Table 7 confirms the
2025 split. Discards are described as negligible. Division 5.a landings are
a source for the age-structured catch data. A separate aggregate biomass
likelihood for those landings has not been established. No national totals
were added as separate fleets. The precise years and weights assigned to
individual catch observations within the likelihood remain unverified.

The combined catch in Table 10 agrees with [Standard Graphs key 22530](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22530)
for all 47 historical years. It equals the sum of Tables 8 and 9 in 34
years. Eight discrepancies are one tonne in absolute value. Larger differences
are shown below, with the assessment summary minus the two regional totals.

| Year | Division 5.a (t) | Subarea 14 (t) | Table 10 (t) | Difference (t) |
| --- | ---: | ---: | ---: | ---: |
| 2014 | 6,163 | 254 | 6,469 | 52 |
| 2015 | 4,836 | 1,599 | 6,493 | 58 |
| 2020 | 3,187 | 157 | 3,411 | 67 |
| 2023 | 3,047 | 764 | 3,823 | 12 |
| 2025 | 2,105 | 457 | 3,019 | 457 |

Only in 2025 does the summary equal the Division 5.a total plus twice the
Subarea 14 total. Table 7 gives 2,562 t for 2025. The cause of the difference
and the numeric total used inside SAM are unresolved. The two regional
series retain their original values. No replacement total was calculated for
import. MFRI's separate landing tables also differ slightly in some years,
including 2015. Both regional series here use the same ICES advice edition.

## Biology and observations

Table 5 specifies M = 0.15 per year for all ages in every year. The fixed
vector is recorded once for ages 1–10. The 2026 spring and autumn survey
fits show these ten ages. The [2022 benchmark](https://doi.org/10.17895/ices.pub.19663971.v1)
working document WD03 describes age 10 as the plus group. MFRI's 2026
figures label the terminal panel 10. The precise current aggregation code
remains unverified.

The Icelandic spring groundfish survey (G3239) supplies stock weights.
The autumn survey (G4493) supplies the maturity observations. The April
gillnet survey (N2702) is the third index. MFRI describes March spring
weights as the mean weights used for spawning biomass. The exact survey
fractions and the numerical catch-at-age and survey data are unresolved.
Figures 20–23 distinguish observations from fits, but the plotted index
scale does not specify enough detail to recover original magnitudes reliably.

### Figure 15 stock weights

The importer reads the original 1728 by 1152 PNG embedded in the English
report. It uses the year ticks from 1985 to 2025 and two labelled horizontal
grid lines in each age panel. The bars extend above and below a horizontal
mean. Adjacent bars partly overlap. The cohort colour repeats after twelve
years. A narrow strip on the left of each bar identifies its visible edge.
A wider scan for the same cohort colour must yield that same endpoint.
A mark must span at least two rows and lie on one side of the mean.
The importer omits 12 ambiguous marks, the unplotted age 1 and the 2026
survey year. It makes no substitutions for those gaps.

The 357 retained weights for ages 2–10 are approximate readings in grams
per fish labelled `digitized`. They describe the survey-based stock weights
in Division 5.a. One image pixel corresponds to 0.19–4.64 g depending on
the panel. The test compares independent readings at the first year, peaks,
intermediate and terminal years, checks the twelve gaps, and retains the
source panel units. Resolution is separate from biological uncertainty.
The native input matrix and any internal replacements or smoothing have
not been recovered. Maturity and catch weights remain unresolved.

## Output checks

The 191 aggregate output rows preserve Standard Graphs estimates through
2025 and the 2026 forecast for recruitment at age 1, SSB and total biomass.
Table 10 states that High and Low delimit 95% confidence intervals. Its
recruitment and SSB series match Standard Graphs at the displayed precision.
Fishing mortality for ages 7–10 differs by up to 0.005 per year because
Table 10 prints fewer decimals. The [published graph table](https://standardgraphs.ices.dk/ViewCharts.aspx?key=22530)
identifies the 2.5% and 97.5% limits. It also rounds some Fbar entries
to two decimals. The more precise Standard Graphs source data are retained
without changing values or limits. Total biomass is
absent from Table 10, so its interval coverage remains unspecified.
Numbers and fishing mortality at age remain unavailable.

## Native source search

The [2023 stock-annex record](https://doi.org/10.17895/ices.pub.23599668.v1)
had no attached file in the Figshare API, including version 1.
The public SAM directories [usk5a14](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/usk5a14/data/)
and [tuskIceland](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/tuskIceland/data/)
both end their catch matrices in 2020 and their survey and stock-weight
data in 2021. The latter case also uses ages 3–8. Neither is the 2026
production run. A search of ICES TAF did not identify matching files.
The [2023 MFRI report](https://www.hafogvatn.is/static/extras/images/19-tusk_tr1388162.pdf)
and benchmark describe earlier methods. No observations were transferred
from those runs.

The [manifest](../provenance/ices_tusk_5a14_2026/sources.csv) gives URLs,
retrieval dates, sizes and checksums for the original files under
`source_cache/ices_tusk_5a14/ices_tusk_5a14_2026/`. The outstanding request is
for the 2026 SAM data and configuration with catch, stock and catch weights,
maturity, index scales, survey timing and regional catch accounting, together
with the fitted age-specific outputs.

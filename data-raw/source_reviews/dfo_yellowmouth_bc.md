# Yellowmouth Rockfish

SAIO stock `dfo_yellowmouth_bc`. Assessment `dfo_yellowmouth_2021`.

Reviewed 2026-11-03. The current DFO unit is the coastwide Yellowmouth Rockfish stock in PMFC areas 3CD and 5ABCDE; area 4B is excluded. No Charbonneau–Keith identifier was matched. The latest detailed production assessment located is the 2021 assessment, published as DFO Research Document 2022/010 with advice in Science Advisory Report 2022/001. The 2025/26 Groundfish IFMP anticipated an update in 2024, but the 2026/27 plan identifies other forthcoming advice and no later Yellowmouth assessment. The 2021 run remains the latest detailed run found in this review.

## Assessment and recovered source data

The assessment is an annual, two-sex Stock Synthesis 3.30.17.01 model with age classes 1–60 and age 60 as the accumulator. Its 1935–2021 catch history is treated as one fishery, Trawl+, combining five catch sources. The report states that catches are known without error and occur midyear. It estimates the population at the beginning of 2022.

The five archived Base files agree on 87 annual Trawl+ catches for 1935-2021. Table A.4 gives rounded values and a partial 2021 catch of 298 t through June. The final year repeats the 2020 value of 1,056.94894 t in the model.

Four fishery-independent biomass series in tonnes have the following survey years.

- Goose Island Gully: 1967, 1969, 1971, 1973, 1976, 1977, 1984, 1994.
- Queen Charlotte Sound: 2003, 2004, 2005, 2007, 2009, 2011, 2013, 2015, 2017, 2019.
- West Coast Vancouver Island: 2004, 2006, 2008, 2010, 2012, 2014, 2016, 2018.
- West Coast Haida Gwaii: 2006, 2007, 2008, 2010, 2012, 2016, 2018, 2020.

All 34 survey indices agree with the original SS3 observations. Table B estimates from Eq. B.4 and reported bootstrap CVs, analytic CVs and intervals remain available separately. The native SE column is the log-scale uncertainty supplied for the lognormal index likelihood. It differs from the rounded bootstrap CV series for some fleets.

The T3 and T4 biomass years in Table E.1 appear to be transposed. Tables B.10 and B.13 and the survey descriptions identify the WCVI and WCHG series. The WCHG age sample in 1997 is retained. The 1997 WCHG biomass estimate in Table B.13 falls outside the index years in Table E.1.

The bottom-trawl CPUE index covers 1996-2020 with midyear timing. Table C.9 gives rounded values and bootstrap 95% intervals and standard errors on the relative-index scale. The recovered values retain the finer native precision. The SS3 input errors include process error and are separate from the initial SEs.

The time-invariant female maturity input is recorded for ages 1–60: zero at ages 1–4, the model values from Table D.6 for ages 5–16, and one from age 17 onward. The source also provides the fixed biological parameter values used to derive weights-at-age: coastwide survey length-weight parameters by sex from Table D.2, and von Bertalanffy growth parameters from Table D.4. The final numeric weight-at-age surface is not tabulated, so it is not presented as a direct source observation.

Table E.1 gives the years with age-composition observations for the commercial fishery and four surveys. Those year sets, the midyear timing, and the survey age-composition weight of 0.25 are recorded as assumptions. The report explains that survey age compositions were downweighted because they did not consistently track cohorts.

### Native Base observations verified on 2027-01-01

The [pinned coastwide Base archive](https://github.com/pbs-software/pbs-synth/tree/85639c2f124265aaddb198c17f2978c24f512d2e/models/input/2021/YMR/CST/Base) identifies runs 77, 71, 75, 72 and 76 with fixed M of 0.04, 0.045, 0.05, 0.055 and 0.06. Their .01 starter files name the corresponding data and controls. The five data files are identical. The archive headers identify SS3 3.30.16.00, while the report identifies 3.30.17.01. Shared data are corroborated by the published tables, age years and observed bars. The archive does not verify the final executable or provide its posterior outputs.

The report describes midyear timing in Appendix E.2, assumptions 13 and 14. In data lines 14-17 and 32-36 a single 12-month season has two subseasons. Survey fleets 2-5 use explicit month 6 for both indices and age samples. The [3.30.16.00](https://github.com/nmfs-ost/ss3-source-code/blob/80aa78251622a7c4a46197cbc92faeb9daa2df53/SS_global.tpl#L141-L210) and [3.30.17.01](https://github.com/nmfs-ost/ss3-source-code/blob/621d755a3358fc7895b724a7809464790cbef72f/SS_global.tpl#L165-L235) timing functions convert this to (6-1)/12. Trawl+ has timing flag -1 and no month override. The [Pope branch](https://github.com/nmfs-ost/ss3-source-code/blob/621d755a3358fc7895b724a7809464790cbef72f/SS_expval.tpl#L52-L63) applies at midyear, including the CPUE and fishery compositions. We retain 0.5 for Trawl+ and use 5/12 for the four surveys.

The 53 panels contain 6,360 proportions by number for two sexes and ages 1-60+, including source zeros. The fleets contribute 28 Trawl+, 9 Queen Charlotte Sound, 4 west coast Vancouver Island, 9 west coast Haida Gwaii and 3 Goose Island Gully panels. Each joint vector sums to one within 2e-8. The supplied Nsamp ranges from 2 to 19 before reweighting. The fishery multipliers for the five separate runs are stored as assumptions. Each survey uses 0.25. All panels specify partition 0 and ageing error key 2 with 61 true-age means and SDs. No sample references key 1. Avoid treating the survey compositions as age-specific abundance indices.

The importer independently re-reads the 2,867 distinguishable bars in Figures F.3, F.5, F.7, F.9 and F.11. Every readable year, fleet, sex and age maps to a positive source cell. Each panel correlates above 0.95, and the largest absolute discrepancy is below 0.023. The 3,493 other cells come directly from SS3. The source test checks all 53 mean ages against Figure F.14 within one year.

## Recovered official outputs

Table F.4 reports posterior quantiles for the composite base case, pooling 10,000 MCMC samples from five component runs with fixed M values 0.04, 0.045, 0.05, 0.055, and 0.06. The database records all 13 quantities in the table. For example, start-of-2022 female spawning biomass has a median of 18,001 t and 5th/95th percentiles of 10,070 and 42,533 t. The 5th and 95th percentiles form a central 90% posterior interval, not a 95% interval; no standard error is reported.

Figure F.27 adds female SSB for 1935–2021. The 1935 median of 26,385 t is from the text in Appendix F.2.3. Its interval and subsequent years are read from the plot. The 2022 table row takes precedence. The blue credible envelope and central curve were calibrated at 37 t per pixel. Figure F.30 adds both-sex age-0 recruitment in thousands for 1935–2022 except 1992–95 and 1998, when boxplot strokes overlap. The vertical resolution is 57 thousand fish per pixel. Both series are rounded to the nearest 100 in their respective units. The four largest recruitment medians match the years identified in the text. Figure 4 specifies the central 90% interval. Projections are excluded. Numerical N-at-age and instantaneous F-at-age series were not recovered. M is fixed in the five component runs and is not an estimated output; the report's fishing-pressure summaries are exploitation rates, not F-at-age.

## Remaining source gaps

Exact weight-at-age schedules, full posterior draws, numeric annual SSB and recruitment and annual N and F at age remain unavailable. The public gftrends subset has 500 draws and a 2022 median near 18,151 t, which differs from the 10,000-draw composite in Table F.4. It was excluded. Inputs and outputs remain partial.

## Sources

- [DFO Research Document 2022/010](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41091449.pdf), detailed 2021 assessment.
- [DFO Science Advisory Report 2022/001](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4103336x.pdf), assessment advice.
- [DFO CSAS publication record](https://csas-scas.dfo-mpo.gc.ca/publications/96b903ca-fd67-4275-8236-84df0597b400).
- [2025/26 Groundfish IFMP](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4127698x.pdf).
- [2026/27 Groundfish IFMP summary](https://www.pac.dfo-mpo.gc.ca/fm-gp/mplans/ground-fond-ifmp-pgip-sm-eng.html).

The detailed report, advice report, IFMP and current plan summary are cached under the gitignored source cache for this stock. The source manifest records the retrieval URL, date, size and SHA-256 checksum.

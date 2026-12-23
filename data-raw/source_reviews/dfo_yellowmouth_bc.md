# Yellowmouth Rockfish

SAIO stock `dfo_yellowmouth_bc`. Assessment `dfo_yellowmouth_2021`.

Reviewed 2026-11-03. The current DFO unit is the coastwide Yellowmouth Rockfish stock in PMFC areas 3CD and 5ABCDE; area 4B is excluded. No Charbonneau–Keith identifier was matched. The latest detailed production assessment located is the 2021 assessment, published as DFO Research Document 2022/010 with advice in Science Advisory Report 2022/001. The 2025/26 Groundfish IFMP anticipated an update in 2024, but the 2026/27 plan identifies other forthcoming advice and no later Yellowmouth assessment. The 2021 run remains the latest detailed run found in this review.

## Assessment and recovered source data

The assessment is an annual, two-sex Stock Synthesis 3.30.17.01 model with age classes 1–60 and age 60 as the accumulator. Its 1935–2021 catch history is treated as one fishery, Trawl+, combining five catch sources. The report states that catches are known without error and occur midyear. It estimates the population at the beginning of 2022.

The source import records 87 annual Trawl+ catch inputs for 1935–2021 from Table A.4. Values are rounded as printed in the report. Table A.4 gives a partial 2021 catch of 298 t through June, but explicitly says the model used the 2020 total of 1,057 t for 2021; that carry-forward is recorded as a documented reconstruction.

Four fishery-independent survey biomass series are imported in tonnes, with midyear timing:

- Goose Island Gully: 1967, 1969, 1971, 1973, 1976, 1977, 1984, 1994.
- Queen Charlotte Sound: 2003, 2004, 2005, 2007, 2009, 2011, 2013, 2015, 2017, 2019.
- West Coast Vancouver Island: 2004, 2006, 2008, 2010, 2012, 2014, 2016, 2018.
- West Coast Haida Gwaii: 2006, 2007, 2008, 2010, 2012, 2016, 2018, 2020.

The imported point estimates are the Table B estimates from Eq. B.4. The report also gives bootstrap means, 95% bootstrap intervals, bootstrap CVs from 1,000 resamples, and analytic CVs. The import keeps the bootstrap CV as the numeric precision record and preserves both CV values and interval bounds in the corresponding observation notes. The report does not establish which CV series was supplied to the production model.

The T3 and T4 biomass years in Table E.1 appear to be transposed. Tables B.10 and B.13 and the survey descriptions identify the WCVI and WCHG series. The WCHG age sample in 1997 is retained. The 1997 WCHG biomass estimate in Table B.13 falls outside the index years in Table E.1.

The combined delta-lognormal commercial bottom-trawl CPUE index is imported for 1996–2020. It is a relative index scaled to geometric mean 1.0, with midyear timing. Table C.9 reports bootstrap 95% intervals and standard errors from 100 replicates; the standard errors are preserved on the relative-index scale. The report says they were used as initial CVs in the assessment.

The time-invariant female maturity input is recorded for ages 1–60: zero at ages 1–4, the model values from Table D.6 for ages 5–16, and one from age 17 onward. The source also provides the fixed biological parameter values used to derive weights-at-age: coastwide survey length-weight parameters by sex from Table D.2, and von Bertalanffy growth parameters from Table D.4. The final numeric weight-at-age surface is not tabulated, so it is not presented as a direct source observation.

Table E.1 gives the years with age-composition observations for the commercial fishery and four surveys. Those year sets, the midyear timing, and the survey age-composition weight of 0.25 are recorded as assumptions. The report explains that survey age compositions were downweighted because they did not consistently track cohorts.

### Observed age proportions recovered from figures, 2026-12-23

Figures F.3, F.5, F.7, F.9 and F.11 (pp. 194–202) show Run 75 observations above and below the baseline. The orange bars show females and green bars males, with one joint denominator. The import preserves 2,867 distinguishable cells across 53 partial panels. Avoid treating the survey compositions as age-specific abundance indices.

| Series | Panels | Retained cells |
|---|---:|---:|
| Trawl+ | 28 | 1,404 |
| Queen Charlotte Sound | 9 | 545 |
| West Coast Vancouver Island | 4 | 178 |
| West Coast Haida Gwaii | 9 | 596 |
| Goose Island Gully | 3 | 144 |

The extraction uses native pixels from the checksum-verified PDF. The 0–60 age ticks and 0.05 interval marks calibrate bar centres and heights. One pixel spans approximately 0.00038–0.00101 in proportion. A single coloured row beside the grey zero line could be just the outline of a bar. The importer omits 517 such cells by requiring a height of at least two native pixels from the centre of the line. Predicted curves can obscure small bars. Male bars touching the lower frame in QCS 2015, WCHG 2016 and GIG 1994 may be clipped and are omitted.

Missing cells remain unknown. Retained proportions use the original denominator and sum to 0.7496–1.0047 per panel. Six sums are below 0.90, including the three clipped panels and Trawl+ in 1993, 2002 and 2017. As a check on year and age assignments, means over the retained bars were compared with all 53 observed mean ages in Figure F.14. Differences were under 1.8 years for Trawl+ and under 2.9 years across all panels. The largest discrepancy was in GIG 1994.

## Recovered official outputs

Table F.4 reports posterior quantiles for the composite base case, pooling 10,000 MCMC samples from five component runs with fixed M values 0.04, 0.045, 0.05, 0.055, and 0.06. The database records all 13 quantities in the table. For example, start-of-2022 female spawning biomass has a median of 18,001 t and 5th/95th percentiles of 10,070 and 42,533 t. The 5th and 95th percentiles form a central 90% posterior interval, not a 95% interval; no standard error is reported.

Figure F.27 adds female SSB for 1935–2021. The 1935 median of 26,385 t is from the text in Appendix F.2.3. Its interval and subsequent years are read from the plot. The 2022 table row takes precedence. The blue credible envelope and central curve were calibrated at 37 t per pixel. Figure F.30 adds both-sex age-0 recruitment in thousands for 1935–2022 except 1992–95 and 1998, when boxplot strokes overlap. The vertical resolution is 57 thousand fish per pixel. Both series are rounded to the nearest 100 in their respective units. The four largest recruitment medians match the years identified in the text. Figure 4 specifies the central 90% interval. Projections are excluded. Numerical N-at-age and instantaneous F-at-age series were not recovered. M is fixed in the five component runs and is not an estimated output; the report's fishing-pressure summaries are exploitation rates, not F-at-age.

## Remaining source gaps

No run-matched native Stock Synthesis input/output bundle or numeric age-composition matrices were located. Commercial and survey age compositions are shown in figures, but exact age vectors and the original annual catch vector remain unavailable. Sample counts and adjusted sample sizes printed in the panels were not transcribed. The catch table is rounded. The survey tables report both bootstrap and analytic CVs without identifying the version used in the production run. The fixed weight-at-age surface can be reconstructed from the recorded biological parameters, but the report's age-class convention must be followed and the result verified before it is treated as a verified age-specific source surface. Exact numeric annual SSB/recruitment and age-specific N/F outputs remain unavailable.

This is a partial source record: it contains run-specific catch, index, biological, assumption and reference-point data, but does not recover the complete official likelihood inputs or output trajectories. The survey compositions are samples, not standardized age-specific abundance indices.

## Sources

- [DFO Research Document 2022/010](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41091449.pdf), detailed 2021 assessment.
- [DFO Science Advisory Report 2022/001](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4103336x.pdf), assessment advice.
- [DFO CSAS publication record](https://csas-scas.dfo-mpo.gc.ca/publications/96b903ca-fd67-4275-8236-84df0597b400).
- [2025/26 Groundfish IFMP](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4127698x.pdf).
- [2026/27 Groundfish IFMP summary](https://www.pac.dfo-mpo.gc.ca/fm-gp/mplans/ground-fond-ifmp-pgip-sm-eng.html).

The detailed report, advice report, IFMP and current plan summary are cached under the gitignored source cache for this stock. The source manifest records the retrieval URL, date, size and SHA-256 checksum.

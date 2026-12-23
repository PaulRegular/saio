# Southern Gulf of St. Lawrence 4T American plaice

## Assessment records

The most recent full assessment is the March 2016 VPA, published as DFO Research Document 2016/057. The later 2024 indicator update, published in 2025 as Science Response 2025/010, is recorded separately: it reports a survey-derived biomass indicator and does not replace the 2016 population assessment. No later detailed population-model run was identified.

## Sources and cached copies

- DFO Research Document 2016/057, *Assessment of the southern Gulf of St. Lawrence (NAFO Division 4T) stock of American plaice*: https://waves-vagues.dfo-mpo.gc.ca/Library/365839.pdf
- DFO Science Response 2025/010, *Gulf of St. Lawrence NAFO Division 4T American Plaice ... Stock Indicators to 2024*: https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41282851.pdf
- [2016 ADMB inputs](https://github.com/ricardd/NAFO-4T-plaice-VPA-2016/blob/38c9dc4be92ce14108af2e4b338a62b305166ecd/pla16m14p.dat) and [model code](https://github.com/ricardd/NAFO-4T-plaice-VPA-2016/blob/38c9dc4be92ce14108af2e4b338a62b305166ecd/pla16m14p.tpl), pinned to the same revision.

The [source manifest](../provenance/dfo_american_plaice_4t_2016/sources.csv) records the files cached under `source_cache/ck_dfo_platessoides_4t/dfo_american_plaice_4t_2016/`. The file header, age groups, two RV periods, Sentinel years and agreement with the published tables identify the 1976–2015 assessment inputs. The source also includes projection settings through 2025. Those years are outside the historical series.

## 2016 assessment inputs and model

The source VPA covers 1976–2015 and ages 4–16+, with age 16 as the plus group. The database retains commercial catch-at-age including estimated discards, the DFO research-vessel survey index, the mobile-gear sentinel survey index, January 1 population weights-at-age, and annual maturity-at-age. The catch and survey age values are reported in thousands of fish; weights are kg/fish and maturity values are proportions.

SAIO uses the original values from `pla16m14p.dat`. The importer transposes each matrix to put years in rows and ages in columns. All 2,236 values agree with DFO Tables 2–6 to the precision printed. The maximum absolute differences were 0.50 thousand fish for catches, 0.05 thousand for RV, zero for Sentinel, 0.00050 kg for weights and 0.000333333 for maturity. All 40 annual catch totals agree within 0.47 thousand fish.

Seven catches reported as zero in Table 2 were positive in the VPA. At age 4 the catches were 0.28, 0.15, 0.26, 0.33 and 0.11 thousand fish in 2008, 2009, 2011, 2012 and 2013. The remaining catches were 0.25 thousand at age 16+ in 2014 and 0.12 thousand at age 14 in 2015.

The RV matrices cover 1976–2002 and 2004–2015. All 13 ages are missing in 2003 because the vessel was uncalibrated. The mobile Sentinel matrix covers 2003–2015. The VPA uses mid-September for RV and mid-August for Sentinel. The model fractions of the year are 8.5 × 0.083333 and 7.5 × 0.083333, respectively (data line 23 and template lines 335, 349 and 367). SAIO stores both indices in their original units.

The VPA uses the January 1 population weights (`wt_a`, lines 90–102) and maturity (`mat_a`, lines 108–120) for spawning biomass. The separate `CwtAge` block serves the projection calculation. The age-16+ weight in 2003 is zero in both `wt_a` and Table 5. Its biological explanation remains unknown.

The source estimates separate log-scale M random walks for ages 4–9 and 10+. Their annual log increments have mean zero and fixed SD 0.075. Initial-M prior means are 0.6 and 0.3, respectively; both normal priors have SD 0.05 per year (template lines 381–392). The lognormal abundance-index likelihood estimates separate age-specific q and observation-error variances for each survey. Log q ranges from −5 to 0 for RV and −5 to 0.5 for Sentinel (template lines 79–80). Catch-at-age is an input to the VPA, not a catch-observation likelihood. The VPA is implemented in ADMB. The report describes 144 estimated parameters and reports parameter and population estimates as medians of 5,000 retained MCMC samples.

Table 6 uses median post-1996 maturity-curve coefficients for 1976–1996. Because recent maturity coding was considered unreliable, the 2012 proportions were carried forward through 2015. Weights are adjusted from the September survey to the model's January 1 population state.

## Outputs and remaining gaps

The [DFO rebuilding plan](https://www.dfo-mpo.gc.ca/fisheries-peches/ifmp-gmp/groundfish-poisson-fond/american-plaice-plie-canadienne-eng.html) identifies the same 1976–2015 VPA and supplies numerical text tables for Figures 2, 4 and 5. These replace pixel readings of research document Figures 23 and 21, including three obscured M estimates and seven missing F estimates. The tabulated values are labelled `official_table`. The captions and 2016 report (p. 7) specify medians and 95% credible intervals, although the SSB and mortality column headings say mean. SSB is converted from kt to tonnes. The text's 55,023 t in 2015 takes precedence over the rounded 55 kt. Its limits are 42–76 kt.

Figure 4 reports instantaneous rates for ages 4–9 and 10+ to four decimals. The ADMB template (lines 285–299) weights fishing mortality within each group by January abundance. The 10+ series peaks in 1991 as shown in the table and the assessment. The plan's description says 1992. Near-zero F at ages 4–9 is positive in years previously indistinguishable from zero in the plot. Grouped rates do not identify individual ages or joint uncertainty.

Figure 5 tabulates recruitment in billions, converted to thousand fish. The reported medians differ from the January age-4 numbers in Table 7 in every year. For example, in 2015 the two values are 397,000 and 528,392 thousand fish. The recruitment panel of Figure 24 pairs 2015 recruits with 2011 spawning biomass and is consistent with 0.397 billion. The source does not reconcile the difference. Retain both series under their own measures and do not attach Figure 5 limits to Table 7. Total abundance sums the Table 7 values without uncertainty. The record remains partial because individual F, catchability and survey error estimates are not tabulated.

The 2024 indicator update reports a three-year moving average of survey-derived biomass for fish at least 30 cm long: 1.25 kg/tow for 2024. This is not SSB and is stored only on its separate indicator-update record.

The historical input matrices are complete. The posterior parameter draws remain unavailable.

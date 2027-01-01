# ICES North Sea witch flounder, 2026 assessment

**Stock:** `ices_wit_27_3a47d` (`wit.27.3a47d`)  
**Assessment:** `ices_wit_27_3a47d_2026`  
**Review date:** 2026-11-15  
**Official source:** [WGNSSK 2026, section 23](https://doi.org/10.17895/ices.pub.32676345.v2)  
**Applied model:** SAM, ages 1-10+, terminal assessment year 2025.

This is the current Northeast Atlantic witch flounder unit in Subarea 4 and divisions 3.a and 7.d. The pinned [ICES 2026 assessment repository](https://github.com/ices-advice/2026_wit.27.3a47d/tree/030bc61156d1369af85e77afd8f7c17d1d50ca0a/2026_wit.27.3a47d_assessment) identifies the applied run. The numerical input objects are not in the public code archive.

## Data imported

The chapter supplies 813 inputs and 1,824 output values. The native run adds 355 inputs.

- Tables 23.2 and 23.4 report landings in tonnes for 1950–2008 and catches by age in fish for 2009–2025. The 170 catch values agree with native thousands times 1,000 within one fish. The 170 landings fractions for those years come from SAM.
- **Weights and biology:** Tables 23.5a-c landings, discard, and total catch weight-at-age in kg for ages 1-10+ in 2009-2025; Table 23.6 constant stock weight-at-age; Table 23.7 fixed maturity; and fixed M=0.2 per year for all ages and years. Age 10 is the assessment plus group. The maturity value for 10+ is the report's 0.851 mean for ages 10-12.
- **Survey indices:** Table 23.1 aggregate fishable-stock biomass in kg/hour: IBTS Q1 for 1983-2008 and combined IBTS-BTS Q3 for 1991-2008. Only the assessment-used series through 2008 are imported. More recent values in the report table are explicitly described as not included in the assessment.
- **Outputs:** Table 23.8 recruitment at age 1, SSB, Fbar ages 4-8, and total stock biomass for 1950-2025, with 95% confidence bounds; Table 23.9 F-at-age and Table 23.10 N-at-age for ages 1-10+ over 1950-2025. N-at-age is reported in thousands of fish. The report says age information was used only from 2009; earlier age-specific outputs are model estimates and not direct age observations. Age-specific uncertainty is not tabulated.

The applied archive [wit.27.3a47d_2026](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/wit.27.3a47d_2026/run/) supplies the age-specific indices for 2009–2025. Q1 has 100 cells at ages 2–7+, with two missing cells. Q3 has 85 at ages 2–6+. The survey terminal bins combine ages through the population 10+ group. The 34 combined observations are recorded as `index_by_age_group`. Using the fitted survey timing and catchability, summing the surviving population numbers from age 7 or 6 through 10+ reproduces all 34 log predictions to within 1e-10. A single-age calculation does not. The other 151 observations are single ages. The sampling fractions are 0.09221455 and 0.62754290. The earlier biomass fleets use 0.125 and 0.875. Their native values divided by one million agree with Table 23.1 within rounding. These earlier values retain table units.

The run includes pre-1950 initialization years. Only the 760 N and 760 F cells for the official period from 1950 were matched at reported precision. For this run SAIO retains the published point estimates and adds the conditional log-scale standard errors from SAM `fit$plsd$logN` and `fit$plsd$logF`. The fitted configuration maps each age to the corresponding F state. Ages sharing an F state share its standard error. The errors are not natural-scale standard deviations.

The age-index physical multipliers remain unverified. Public archive identification rests on the reported state and observation comparisons.

## Provenance

The official report, pinned model archive, ICES Standard Graphs data page, and the report text extraction used for transcription are cached under `source_cache/shared/ices_witch_northsea_2026/`. Their URLs, revisions, retrieval dates, sizes, and checksums are recorded in [`data-raw/provenance/ices_wit_27_3a47d_2026/sources.csv`](../provenance/ices_wit_27_3a47d_2026/sources.csv). The report PDF was retrieved on 2026-10-28; its SHA-256 is `0e98d2913f9ea7418a4aba115785ab831a24376cc73f6b214be23efdb632d81d`.


See the [2026 source manifest](../provenance/ices_europe_2026/sources.csv) and [independent checks](../tests/test_ices_europe_2026.R). Reviewed 1 January 2027.

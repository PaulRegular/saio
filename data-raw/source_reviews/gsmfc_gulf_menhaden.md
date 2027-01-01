# Gulf menhaden, Gulf of Mexico

## GSMFC 2024 update, `gsmfc_gulf_menhaden_2024`

[SEDAR 97](https://sedarweb.org/assessments/sedar-97-gulf-of-mexico-menhaden/)
identifies the official operational update presented in October 2024. NOAA
Beaufort supplied the Beaufort Assessment Model (BAM) for the Gulf States Marine
Fisheries Commission. The [final report, GSMFC 328](https://sedarweb.org/documents/sedar-97-gsmfc-menhaden-stock-assessment-report/)
assesses one coastwide population of *Brevoortia patronus* in 1977–2023 and
recommends another update in 2027. This is distinct from Atlantic menhaden,
*B. tyrannus*. The RAM identifier MENATGM is a lead to the unit, with all
observations and estimates taken from the official assessment sources.

## Inputs and fixed settings

The update retains the [2018 SEDAR 63 benchmark](https://sedarweb.org/documents/sedar-63-stock-assessment-report/)
configuration and fixed inputs (update sections 3 and 4.1.3). Its annual
observations supersede the older series, including revised recreational
landings. No public native 2024 run was identified on the project page.

- Table 1 reports age 0 through 4+ female maturity, M, eggs per mature female
  and January 1 weights in grams. These agree with Appendix A2 of the benchmark.
  Its fixed female fraction is 0.5 at each age. The separate fishing-year weights
  are 35.9, 89.3, 140.4, 179.9 and 207.6 g. Appendix A1 assigns this vector
  through `wgt_middle` to landings. Keep the reported zero age-0 spawning weight.
- Table 2 combines reduction, bait and recreational landings in thousands of
  metric tons. Table 5 gives number proportions for reduction only. The model
  uses one fleet and reports that reduction accounts for about 99% of landings.
  Keep the two observations separate. No catch numbers at age were imputed.
- Table 3 gives standardized relative abundance and annual CVs. Appendix A1
  evaluates the January–June juvenile seine survey at 0.25 of the year and the
  April–September Louisiana gillnet survey at 0.5. The seine selects age 0 only.
  The gillnet index starts in 1988 and covers multiple ages. Section 4.2.1
  confirms weight 4 for that index. The benchmark code divides the CV by the
  likelihood weight before converting to log variance. Retain the published CVs
  unchanged. The current numerical file is needed to verify the effective error
  scale since the older gillnet file used a constant CV of 0.25.
- Table 4 gives gillnet length proportions for 1996–2023, despite the earlier
  start in the Figure 8 caption. Its 15 printed midpoints span 85–225 mm. The
  benchmark lists 22 bins through 295 mm. The update does not establish the
  contents of any higher bins or whether they were pooled. The printed rows
  sum to 0.97–1.01. Table 5 rows sum to 0.999–1.001. Preserve both tables
  without rescaling or inserting zeros. Current annual trip and set counts for
  the Dirichlet multinomial likelihoods were unavailable.

## What the estimates mean

Tables 6–9 provide January 1 abundance (billions of fish), ages 1–4+ biomass
(thousands of metric tons), full and age-specific F, spawning output and status
ratios. Recruitment is the age-0 column of Table 6. The report calls spawning
output SSB but measures it as billions of eggs. The check multiplies N at each
age by female fraction, maturity and fecundity and sums across ages. These
totals and the age-specific biomass products agree within rounding.

Section 4.1.3 puts the second age-1 selectivity block in 1997. Figure 14,
the benchmark code and the ratios of age-1 F to full F support 1996. The
ratios fall from about 0.28–0.29 through 1995 to 0.14–0.16 thereafter.
The methods describe age-0 selectivity as zero. The benchmark fixes its
logit at −9, so a small positive value rounds to zero. Preserve Table 9 as
printed, including age-0 zeros, alongside the positive observed age fractions.

Table 10 and section 4.2.2 supply the reference points, 2021–2023 geometric
means and equilibrium landings. The 2024 values in Figures 11–13 are projections.
Sensitivity analyses and retrospective runs are separate from the base run.
The report describes 5,000 ensemble trials before trimming but does not tabulate
annual uncertainty intervals. Section 4.2.4 reports all retained runs above the
egg threshold and 99% below the fishing mortality threshold for the terminal
period. These frequencies cannot supply annual standard errors.

[Source files](../provenance/gsmfc_gulf_menhaden_2024/sources.csv) ·
[Import](../scripts/gsmfc_gulf_menhaden/import_gsmfc_gulf_menhaden_2024.R) ·
[Checks](../tests/test_gsmfc_gulf_menhaden_2024_source.R)

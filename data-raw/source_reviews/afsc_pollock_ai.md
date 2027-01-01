# Aleutian Islands walleye pollock

## Official run

`afsc_pollock_ai_2024` is the official Model 15.1 retained by the final December
2024 SSC report. The next operational assessment is scheduled for 2026; public
development files do not establish a replacement production run. The starting
catalogue identity is `AFSC_AI_Gadus_chalcogrammus`. The modeled Northern
Regulatory Area is 170°W–170°E. It is separate from EBS and Bogoslof pollock.

The [2024 SAFE report](https://files.npfmc.org/SAFE/2024/AIpollock.pdf) and
pinned files from the [assessment repository](https://github.com/afsc-assessments/AI_pollock)
and [AMAK examples](https://github.com/afsc-assessments/AMAK) are cached with
manifests. The accessible fitted repository files are older runs; they are used
only to investigate conventions, not as 2024 observations or output estimates.

## Source distinctions that affect replication

The current report supplies 1978–2024 catch totals, 18 fishery age compositions,
the NRA survey biomass from 1991 onward, 12 survey age compositions through
2018, and complete annual fishery/survey weights. The model fits biomass and
multinomial compositions separately. Canonical records preserve that structure.
The catch input is Table 1A.1's **Best Estimates** column, which differs from
the adjacent official blend values. The terminal fitted assumption is 5,106 t;
4,482 t is the incomplete September catch. Survey age data before 1991 are
deliberately excluded by the official 2024 model.

The supplied multinomial sizes are retained separately from raw sampling counts
and fitted effective sizes: survey N is 1 in 1991 and 100 thereafter; fishery
weights match the active years in the p.12 table. Published survey CVs are rounded.
The fixed 15×15 ageing-error matrix is retained as assumption rows.

Model 15.1 **estimates** one constant M under a prior with mean 0.2 and CV 0.2.
The reported estimate 0.206 (Table 1A.18) is an output; the Table 1A.15 value
0.21 is a coarser rounding, not a fixed input. Alternative Model 15.2 is excluded.
The adopted maturity schedule is the **GOA** row of Table 1A.14, not the BSAI
row printed above it. Female probabilities and the combined-sex fraction 0.5
are distinguished. The historical framework has March spawning. Exact current
survey timing remains unresolved; summer field timing does not establish an
exact configured fraction.

Recruitment has a Beverton–Holt mean with fixed steepness 0.7. The report's
description of recruitment variability as a variance of 0.6 is not enough to
establish whether that number is an SD in the current implementation; the
production control file has not been recovered. This uncertainty is explicit.
Survival is deterministic. Fishery selectivity is penalized, nonparametric and
time-blocked, with ages 8+ shared; survey selectivity is time-invariant. The q
scalar is fixed to one under normalization over ages 5–12, not independently
fixed at every age.

## Outputs and remaining gaps

Native N is in **billions** of fish, rounded to 0.001 billion. Recruitment has
more precision and natural-scale SEs in **millions**. SSB and biomass come from
the 2024 columns of Table 1A.19, with approximate 95% confidence limits. The
neighboring 2022 columns and 2025 projections are excluded.

## Historical fishing mortality reviewed 2027-01-01

Pages 13-14 of the English SAFE describe separable fishing mortality.
Fishery selectivity has mean one over ages 1-15+, with a common plateau at
ages 8-15+. The four blocks are 1978-1989, 1990-1998, 1999-2007 and
2008-2024. Page 17 explicitly identifies the Table 1A.20 fishery row as
the estimate for 2008-2024. This justifies using it for all 17 historical
years in that block. The adjacent survey row has a different purpose.

The Table 1A.23 heading refers to full selection. Footnote a identifies
column 2 as the arithmetic age mean. Preserve it separately. For each year
multiply that column by the Table 1A.20 fishery row divided by its mean.
The reconstruction uses neither the catch/biomass column nor forecasts.
The 15 values for 2024 retain their previous estimates. Their provenance
has been corrected from official_table to derived_source_output. The
original import helper used the first of two source_type arguments.

The 255 rates are stored as `fishing_mortality_at_age_reconstructed`
to distinguish the derived block from a full reported mortality matrix.
All 255 reconstructed rates reproduce the source age means. The forward
check uses reported beginning-year N, instantaneous F and constant M.
Allow half the displayed last digit for each input, 0.0005 billion fish
for N and 0.0005 in the native scale for mean F, selectivity and M.
The lower survival bound uses the smallest N and highest Z. The upper
bound reverses those choices. The maximum F uses the largest annual mean
and age coefficient with the smallest mean coefficient. Reverse the
choices for the minimum. Sum survivors from ages 14 and 15 for the plus
group. All 224 predicted intervals overlap the next year's rounded N.
The largest absolute residual at point estimates is 0.8431 million fish.
Rounding ranges describe reading precision only.

The [public repository](https://github.com/afsc-assessments/AI_pollock/tree/a8a9fe35f48c49329ef962962a0aa4ef3380e3ee)
contains 2022 assessment files only. In SAFE Figure 1A.15, p. 66, the
young-age markers of the three earlier Model 15.1 curves overlap. The
contours on p. 71 cannot resolve those coefficients. Without a complete
curve the normalization is ambiguous. Do not fill 1978-2007 with the
last curve or invert the rounded N table.

The separate constant population-weight vector for the current run was not
recovered. Annual survey weights remain original survey inputs; they are not
relabeled as native population weights. Input, assumption and output statuses
remain partial. These gaps differ from confirmed fixed q, an absent length
likelihood and deterministic older-age survival.

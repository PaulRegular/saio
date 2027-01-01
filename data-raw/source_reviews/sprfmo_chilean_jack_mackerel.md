# Chilean jack mackerel, Southeast Pacific

## SC14 annual assessment, 2026

[SPRFMO's summary advice](https://sprfmo.int/assets/Meetings/02-SC/14th-SC-2026/Report/SC14-Report-Annex-12-JM-summary-advice.pdf)
compares the same fisheries under two stock hypotheses. The database has
one event, `sprfmo_chilean_jack_mackerel_2026`, covering the full range
and all four fleets. RAM identifier CHTRACCH led to this assessment.
The 2026 scientific advice concerns 2027 catches. Members differed over
the revised stock scale and management response.

The [technical annex](https://github.com/SPRFMO/SC14_JM/tree/72ff041e737b9ce08bafb29155cd44ff3ee20f99/technical-annex-v2)
identifies Model 1.06 as the annual configuration. The standard H1
run uses all data in one stock. Its output rows have a blank `scenario`.
Figure 1 in the summary also gives the alternative H2 results.

| Scenario | Fleets | Indices | Annual M | Stock–recruit years |
|---|---|---|---|---|
| H1, blank | All four | All six | 0.28 | 2000–2023 |
| H2 South | Both Chilean fleets and offshore trawl | Both Chilean acoustic surveys, Chilean and offshore CPUE | 0.28 | 2000–2023 |
| H2 Far North | FarNorth | Peruvian artisanal and industrial CPUE | 0.33 | 1970–2016 |

Do not pool the H1 and H2 results. The H2 components partition the same
fishery data. They have separate recruitment histories and fitted
mortality. The H2 Far North control file also specifies different stock
weights, maturity and selectivity change years. Its biology is recorded
in the assumptions. H2 South shares H1 stock weights and maturity.
The source control files fix steepness at 0.65. The low-steepness
projection runs, operating models and exploratory posterior simulations
are excluded.

## Input coverage and interpretation

The source year grid is 1970–2026, with ages 1–12+. The shared file
`1.06.dat` contains all four fleet catch series, their CVs, six index
series with standard errors, annual fleet and index weights in kg/fish,
and composition data. The control files supply stock weights, maturity
and M. The source age-error matrix is inactive. Full-grid index weights
are model inputs and do not indicate that the index was observed in
every year.

| Series | Composition years |
|---|---|
| N_Chile and SC_Chile_PS | Age, 1980–2026 |
| Offshore_Trawl | Age, 2015–2026 |
| FarNorth | Fork length only, 10–50+ cm, 1972–2026 |
| Chile_AcousCS | Age, 2001–2009 |
| Chile_AcousN | Age, 2006–2007, 2009, 2013–2021 and 2023–2026 |

The database retains raw frequencies and the supplied multinomial
sample sizes. The scale of the frequencies varies, notably for the
northern survey in 2025 and 2026. JJM divides each row by its total.
All normalized rows match the observed compositions saved with the
fits. Raw row sums cannot be interpreted as abundance or removals.
The FarNorth length samples have no observed age breakdown.

The two acoustic indices are in thousand tonnes. The [SC11 survey
report, p. 8](https://www.sprfmo.int/assets/Meetings/02-SC/11th-SC-2023/Jack-Mackerel/SC11-JM15-CHL-Hydroacoustic-assessment-of-CJM-carried-out-in-the-north-and-southcentral-area-of-Chile-2023.pdf)
supports the scale for the central-southern series. The technical annex
confirms that northern values of 3,058.843 and 642.1313 correspond to
about 3.06 and 0.64 million tonnes. Catch rates keep their separate
source scales. The final run excludes the seasonal Peruvian acoustic
indices considered at the benchmark. Survey times use (month − 1) / 12.
The standard errors in `Indexerr` stay on the original scale. JJM
divides them by the observation for the log-scale likelihood.

The 2025 fleet catches are preliminary and the 2026 totals are
full-year projections, even where composition data are available.
The reconciled technical annex and actual data file take precedence
over two descriptions in `SC14_runs.csv`.

- Offshore fleet and CPUE weights for 2025–2026 use the 2020–2024
  mean. The register gives an earlier starting year.
- The 2026 FarNorth total includes an additional 10,000 tonnes.
  The register describes a transfer to the offshore fleet. The active
  file instead gives 110 and 85 thousand tonnes, respectively.

## Estimates and checks

Each run preserves beginning-year numbers in millions, total and
fleet-specific F at age, mean F across all ages, recruitment, spawning
and total biomass in thousand tonnes, fitted catches and index series,
and catchability. A blank fleet on F at age denotes total F. Total
abundance is the sum of the 12 age classes. Its uncertainty remains
blank. The importer checks spawning biomass using stock weights, maturity
and survival through 9.5/12 of the year. It also checks annual biomass,
fleet F sums, recruitment and fitted survey predictions.

JJM reports natural-scale Hessian SEs for the biomass and recruitment
series. The reported limits use two log-scale standard deviations.
They are separate from the exploratory posterior simulations.
Only 1970–2026 is retained. Earlier initialization years, 2027
projection values, most reference points and detailed likelihood
diagnostics are outside this extraction.

The [manifest](../provenance/sprfmo_chilean_jack_mackerel_2026/sources.csv)
records file URLs, revisions and checksums. The [importer](../scripts/sprfmo_chilean_jack_mackerel/import_sprfmo_chilean_jack_mackerel_2026.R)
checks the run files against SPRFMO's own checksums and reads the cache
under `source_cache/sprfmo_chilean_jack_mackerel/sprfmo_chilean_jack_mackerel_2026/`.

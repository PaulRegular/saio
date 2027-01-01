# Pacific cod in West coast Vancouver Island (3CD)

## dfo_pacific_cod_3cd_2023

[Science Response 2024/003](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41231041.pdf) · [Source file](../provenance/dfo_pacific_cod_3cd_2023/sources.csv) · [Importer](../scripts/shared/import_dfo_pacific_cod.R) · [Checks](../tests/test_dfo_pacific_cod.R)

The 2023 stock status update applies only to 3CD (RAM PCODWCVANI).
The data end in 2022. The synoptic indices for Hecate Strait and Queen
Charlotte Sound in Table 1 provide context and are excluded. Table 9
gives the reference commercial mean weights from 2010. Retain the
2017 gap, the survey-based estimates in 2018, 2021 and 2022 and the
source interpolation for 2019 and 2020. These are not weights at age.
DFO evaluated current status without issuing updated catch advice.

Fishing years start on 1 April and use the starting year. The Table 2
total includes Canada and the USA. Never add the total to its components.
Canadian totals include releases at sea. Releases before 1996 rely on
logbooks and rounded components need not sum exactly. Survey years are
calendar years. Biomass estimates precede catchability scaling. The index
notes retain reported bounds and positive set counts, with total sets in
`sample_size`.

The [2018 framework](https://waves-vagues.dfo-mpo.gc.ca/Library/40952290.pdf) describes delay-difference
dynamics. Reference case maturity and selectivity start at age two.
Scenario 5a uses age three. The seven-model composite supplies status
and ratios in Table 5. Keep the posterior medians and central 95% limits.
B is the source model biomass at the beginning of 2023. It is not a
separate estimate of spawning biomass. The F estimate refers to the
preceding fishing year. The natural mortality, unfished recruitment,
steepness and catchabilities in Table 4 apply to the reference case
alone. Exclude forecasts and maximum posterior density estimates.

Commercial catch rates, the NMFS triennial series, earlier mean weights
and full annual posterior trajectories remain incomplete. No native
production object was located. Catch and survey numbers at age are
unavailable from these aggregate observations.

# Pacific cod in Hecate Strait and Queen Charlotte Sound (5ABCD)

## dfo_pacific_cod_5abcd_2020

[Science Response 2021/002](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4096629x.pdf) · [Source file](../provenance/dfo_pacific_cod_5abcd_2020/sources.csv) · [Importer](../scripts/shared/import_dfo_pacific_cod.R) · [Checks](../tests/test_dfo_pacific_cod.R)

DFO assessed 5AB and 5CD together in 2020 (RAM PCOD5ABCD). The
[2023 response](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/41231041.pdf) explains on p. 1 why the proposed update
for this area did not proceed. The survey model did not predict commercial
mean weight consistently. Keep the 2020 vintage of Table 3 for all three
Canadian trawl indices. The 2023 report displays revised values for
comparison only. Table 2 extrapolates the 2020 total from two quarters.
Neither 2020 landings nor releases by component were reported.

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
and ratios in Table 9. Keep the posterior medians and central 95% limits.
B is the source model biomass at the beginning of 2021. It is not a
separate estimate of spawning biomass. The F estimate refers to the
preceding fishing year. The natural mortality, unfished recruitment,
steepness and catchabilities in Table 7 apply to the reference case
alone. Exclude forecasts and maximum posterior density estimates.

Commercial catch rates, the mean weights
and full annual posterior trajectories remain incomplete. No native
production object was located. Catch and survey numbers at age are
unavailable from these aggregate observations.

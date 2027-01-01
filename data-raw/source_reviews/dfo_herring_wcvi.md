# West Coast of Vancouver Island Pacific herring

## `dfo_herring_wcvi_2025`

The [2025 SCA report](https://open-science.canada.ca/server/api/core/bitstreams/faf05588-fae4-433c-ae25-626335818619/content)
gives a terminal unscaled spawn index of 47525 tonnes in Table 5 and a
posterior median spawning biomass of 62.16 thousand tonnes in Table 14.
Table 11 reports recruitment at age 2. The annual weight record is limited
to digitized age-3 means. The latest gear-specific age tables remain unavailable.

The 2017 spawn index in Table 5 is 16,476 tonnes. The earlier report's
Table B.12 printed 15.734 thousand tonnes. The difference of 742 tonnes
exceeds rounding precision. Preserve both versions separately.

## `dfo_herring_wcvi_2017`

Use the [2017 report](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/40944670.pdf)
Tables B.5, B.12, B.19 and B.26 for gear catches, spawn indices, sampled
ages and individual weights respectively. Tables 26–27 and 36–37
report spawning biomass, depletion and recruitment separately for AM2 and
AM1. The gear counts are biological samples.

See the [shared review](shared/dfo_pacific_herring_areas.md) for units,
figure validation, source files and unresolved differences. The
[stock script](../scripts/dfo_herring_wcvi/import_2025.R) extracts both runs.

# British Columbia Pacific herring

DFO assesses five major stocks separately. Use the links below for the selected
runs and for the separate 2017 tables. The assessments use years ending June 30.
The [shared manifest](../../provenance/dfo_pacific_herring_2026/sources.csv)
covers the reports and earlier screening sources. Place the files in
`source_cache/shared/dfo_pacific_herring_2026/` and source the relevant
stock script from the repository root for a read-only extraction.

- [Haida Gwaii](../dfo_herring_hg.md), [Central Coast](../dfo_herring_cc.md)
  and [West Coast of Vancouver Island](../dfo_herring_wcvi.md) use the
  [2025 SCA assessment](https://open-science.canada.ca/server/api/core/bitstreams/faf05588-fae4-433c-ae25-626335818619/content).
  Table 2 gives recent landings, excluding spawn on kelp. Tables 3–5 give
  spawn indices in tonnes before scaling by q. Tables 6–8 report parameters
  including M and both survey catchabilities. These M estimates describe a
  parameter rather than the full annual series. Tables 9–14 report age-2
  recruitment in millions, spawning biomass in thousands of tonnes and
  depletion as a ratio. Preserve posterior medians, central 90% intervals
  and separate maximum posterior density estimates (MPD).
- [Prince Rupert District](../dfo_herring_prd.md) uses the [2025 SISCAH
  operating model](https://open-science.canada.ca/server/api/core/bitstreams/0aa912e2-c0d8-4be9-8f6d-1be38d5e5c0e/content)
  through 2024. The [Strait of Georgia](../dfo_herring_sog.md) has a
  separate stock record.

## Age data

The [2017 assessment](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/40944670.pdf)
has complete Appendix B schedules for landed catch in thousands of tonnes by
gear, spawn indices in thousands of tonnes, gear sample counts at ages 2 to
10+ and seine weights in kg. Seine biological sampling includes the test
fishery. Do not interpret the counts as expanded removals or use them to
split the aggregate spawn index. Surface observations end in 1987 and the
dive era begins in 1988. The two 2017 base cases differ in the treatment of
survey catchability. Keep both sets of estimates distinct. Tables 18–37 give
2007–2017 estimates and the model uses the nominal fixed maturity schedule
on p. 14. No 2017 age table fills a cell in a later assessment.

The 2025 SCA report describes the same fixed maturity assumption.
Figure 3 provides annual age-3 seine weights as open circles. The lines
are five-year running means. The [pixel transcription](../../provenance/dfo_pacific_herring_2026/transcriptions/figure3_pixels.csv)
uses the embedded 1338 × 1536 raster with origin at the upper left,
counting from zero. At x = 157 + 14.5867 times years since 1950, locate the
centre of the dark circular outline of radius about 7 pixels. The 0.05 kg
gridlines are y = 281, 860 and 1438 respectively. The 0.20 kg gridline is
205 pixels higher. Round to the nearest gram. Each of the 201 overlapping
annual age-3 readings agrees with the older tables to within 2 g. DFO
imputes missing observations from previous years or the first value, and
the figure does not identify those years. All 225 values remain flagged
as digitized. PRD appears for context only and its figure points are excluded.

The public sample, roe catch and spawn datasets cover multiple revisions.
Exact sample filters, imputations, gear mapping and expansion remain to be
reconciled before using them in a specific run. No exact spawn survey offset,
gear-specific age arrays for the latest assessments or full annual N and F
matrices have been recovered. Avoid inferring ages for the spawn index.

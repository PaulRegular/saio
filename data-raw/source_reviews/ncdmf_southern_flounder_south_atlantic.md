# Southern flounder, US South Atlantic

## `ncdmf_southern_flounder_south_atlantic_2019`

The [2019 update](https://www.deq.nc.gov/marine-fisheries/fisheries-management/southern-flounder/2019-southern-flounder-stock-assessment/open) covers a single North Carolina to eastern Florida unit, 1989–2017, using ASAP 3.0.17. The [August 2024 commission materials](https://www.deq.nc.gov/marine-fisheries/marine-fisheries-commission/august-2024/fishery-management-plans/open#page=124) advise against using the new update for management. Use the 2019 production run and keep its years and assumptions together.

The assessment uses ages 1–4+. PDF p. 59 gives January stock weights and female weights in kg separately. Tables 3.6–3.8 give M, female maturity and the proportion female. Female spawning biomass uses both proportions. Tables 2.2, 2.6 and 2.14 supply commercial tonnes, recreational landings and dead discards in thousands, and shrimp bycatch in individual fish. These totals precede the removal of age 0 and conversion to weight.

The three age-0 and five adult series in Tables 2.16 and 2.18 retain sampling years and reported errors. ASAP advances each juvenile observation to the following January. Table 3.10 gives model CVs by model year. Its first NC120 CV does not align with the first tabulated observation after the shift. Preserve both timelines and leave missing survey years blank. Tables 3.9–3.12 give likelihood settings separately.

Tables 3.17–3.19 give recruitment in thousands, female SSB in tonnes, spawning potential ratio and numbers-weighted F at ages 2–4. The 2017 SSB is 1,031 tonnes with a reported SD of 212 tonnes.

Figures 3.13–3.23 do not resolve the precise age fractions or distinguish every placeholder. Age-1+ fleet removals, annual fleet weights, survey age compositions and adult offsets remain unresolved.

The [source manifest](../provenance/ncdmf_southern_flounder_south_atlantic_2019/sources.csv) identifies the English report used for this partial import. Restore it to `source_cache/ncdmf_southern_flounder_south_atlantic/ncdmf_southern_flounder_south_atlantic_2019/` and run `source("data-raw/scripts/ncdmf_southern_flounder_south_atlantic/import_2019.R")` from the repository root for a read-only extraction. The importer checks the file size and SHA-256 before reading the tables.

# Eastern English Channel plaice (`ple.27.7d`)

## Assessment represented

The record `ices_plaice_english_channel_7d_2026` represents the 2026 ICES advice assessment for plaice in Division 7.d, fitted through 2025 with 2026 forecast estimates. It is linked to the existing Charbonneau–Keith stock row; that catalogue record supplied a crosswalk, not evidence of assessment coverage.

The 2025 WKBNSCS benchmark selected SAM for advice, using ages 1–7 with age 7 as the plus group, age-1 recruitment, fixed age-specific natural mortality, and age-specific UK BTS and FR GFS indices. The benchmark adopted a constant histology-based maturity ogive, age-specific stock weights based on Q2 landings weights, and updated catch/discard series. The native SAM configuration and inputs are cached locally.

## Sources and cache

URLs, retrieval date, pinned revision, and checksums for the source files are recorded in the ignored `source_cache/ck_ices_wgnssk_platessa_ns_7d/ices_plaice_english_channel_7d_2026/manifest.csv`.

- [ICES 2026 advice for `ple.27.7d`](https://doi.org/10.17895/ices.advice.30932276)
- [ICES SAG source data, assessment key 22484](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22484) · [SAG XML](https://sag.ices.dk/SAG_API/StockXmlDownload/22484)
- [WKBNSCS 2025 benchmark report](https://doi.org/10.17895/ices.pub.28715180), particularly the Division 7.d chapter and Table 1.3
- [SAM input/configuration archive](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/ple.27.7d_2026)
- [SAM repository at the locked source revision](https://github.com/fishfollower/SAM/tree/1cc464b80f6f2a4a38b35cce276f13e521761da3/stockassessment)

The archive locks `stockassessment` 0.12.0 at commit `1cc464b80f6f2a4a38b35cce276f13e521761da3`. Its `src/model.R` fits the cached native data and config, but the public `run/model.RData` fitted-object endpoint returned 404. A local fit with the locked package converged (optimizer code 0; objective 630.7586), yet its terminal recruitment and SSB were 79,099 thousand fish and 27,053 tonnes, compared with ICES SAG's 65,433 thousand fish and 21,729 tonnes. The local fit is therefore retained only in the ignored cache and is not used as an official output source.

## Curated coverage

| Record | Coverage | Unit / treatment |
|---|---|---|
| Residual catch numbers at age | 1980–2025, ages 1–7 | Thousand fish; one aggregate catch stream |
| UK BTS index | 1989–2025, ages 1–6 | Native index scale; six 2022 cells absent |
| FR GFS index | 1990–2025, ages 1–6 | Native index scale; age 5 in 1998 absent |
| Stock, catch, landings and discard weights | 1980–2025, ages 1–7 | kg per fish |
| M, maturity, landings fraction and spawning-time inputs | Ages 1–7 | Static source surfaces; M is fixed, and propF/propM are zero |
| Published recruitment, SSB and Fbar | 1980–2025; recruitment and SSB forecast to 2026 | SAG values and 95% intervals retained |

The survey index multipliers are not stated, so observations remain on their native scales. Sampling times are taken from the native SAM data object: 0.625 for the Q3 UK BTS and 0.875 for the Q4 FR GFS. The `cn.dat` heading says “Landings weight at age”, but the SAM object identifies fleet 1 as residual catch. Exponentiated catch numbers multiplied by the native catch weights reproduce the SAG annual catch totals (landings plus discards) to within rounding, supporting the interpretation as the fitted total-catch series. `lf.dat` is all 1.0; it is retained as the native SAM field and is not treated as the observed landed fraction.

The benchmark says 50% of mature Q1 plaice caught in 7.d are allocated to Division 4 and 15% to Division 7.e; recreational catches were excluded as less than 1% of commercial catch. The database preserves the resulting single catch input rather than reconstructing fleet- or quarter-specific records.

## Outputs and limitations

[WGNSSK 2026, chapter 12](https://ndownloader.figshare.com/files/69947223), Tables 12.3.1.1–2, supplies all 322 estimated stock numbers in thousands of fish and 322 annual fishing mortalities. Each spans 1980–2025 and ages 1–7+. Age-1 numbers agree with recruitment within half a thousand fish. The 2026 forecast is separate.

Averaging fishing mortality over ages 3–6 reproduces SAG Fbar within 0.0005 per year. The report also specifies 3–6. The cached SAM configuration says 3–7. Its missing official fit cannot be replaced by local fits. The published tables do not provide uncertainty for the age-specific states.

## Validation

The importer and source test check the native year/age surfaces, missing survey cells, units, sample times, archive revision, SAG intervals, and catch-total consistency. The catch-to-SAG check uses catch numbers times catch weights in thousands of fish and kilograms per fish; the resulting annual tonnes agree with SAG within 1%. The source tests and full database structural validation pass.


See the [2026 source manifest](../provenance/ices_europe_2026/sources.csv) and [independent checks](../tests/test_ices_europe_2026.R). Reviewed 1 January 2027.

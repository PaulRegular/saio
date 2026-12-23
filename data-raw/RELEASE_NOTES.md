# SAIO — Source Recovery, Digitization and Data Corrections

[Download the 23 December 2026 release](https://github.com/PaulRegular/saio/releases/tag/saio-2026-12-23-digitization)

Relative to [saio-2026-12-19-audit](https://github.com/PaulRegular/saio/releases/tag/saio-2026-12-19-audit),
this release revises 16 assessments. The 267 stock IDs, 297 assessment IDs and
five table layouts are unchanged. The release has 5,826 assumptions (+23),
4,734,756 inputs (+5,873) and 5,769,609 outputs (+8,387).

## Corrections to consider when reusing earlier analyses

- **Western Baltic cod, 2025 and 2026.** Two report tables labelled as total
  mortality reproduce fishing mortality in the native models. SAIO retains
  one series of F at age per run and removes 405 rounded duplicates previously
  stored as Z. The 42 annual summaries for 2026 give Fbar for ages 3–5.
  ICES cautions against using these F estimates for advice. The published
  catch-to-SSB ratio is a separate measure.
- **Western Baltic cod, 2026 inputs.** Native observations distinguish missing
  cells from printed zeros. The revision corrects the age assignments for
  landings and discard weights, includes the shared 1985–2014 discard schedule
  and records the survey times and the weights applied to catches in the
  likelihood. See the [source reconciliation](source_reviews/ck_ices_wgbfas_morhua_bs.md).
- **Irish Sea herring, 2026.** The inputs use calendar years. Mean F for ages
  2–4 is an annual rate. The published total catch can differ from the sum
  calculated from the age tables. Both sources are preserved.
- **4T American plaice, 2016.** The original VPA file supplies all 2,236 input
  values, including seven small catches previously rounded to zero. The 2003
  research-vessel survey is missing and the recorded 2003 age-16+ weight is
  zero. The reported recruitment medians differ from January abundance at age 4.
- **3NO cod, 2021.** The 2,539 values read from scanned numerical tables are
  now identified as table entries. The numbers are unchanged.

## Additional observations and historical estimates

- The two West Greenland cod runs include native catch, index, biological
  and fitted state series. The inshore record covers the northern component.
  Gulf of Alaska Pacific cod now includes the biological schedules generated
  by the assessment and corrected growth parameter definitions.
- The 4T plaice and southern Gulf spring herring records include published
  biomass and mortality series with reported limits. Distinguish the date
  of spawning biomass from January biomass.
- Graph readings add historical series for BC Canary Rockfish, Pacific ocean
  perch and Yellowmouth Rockfish, 4T yellowtail flounder, 3LNO American
  plaice, 3M redfish and Gulf of Maine cod. Check each stock review for
  its age range, units and gaps. The yellowtail series is biomass at ages
  5+ and mean M across ages. The 3LNO estimates are suitable for trends only.
- The [Yellowmouth review](source_reviews/dfo_yellowmouth_bc.md) describes
  2,867 distinguishable observed age and sex proportions from 53 partial
  panels. Marks indistinguishable from the baseline are omitted. A missing
  cell carries no implied value, and the proportions retain their original
  denominator.

Look for `source_type = digitized` to identify points read from graphs.
When only the limits came from a figure, the notes identify those fields.
Reported uncertainty and reading precision have different meanings.
The [review register](validation.csv) links the evidence to the source tests.

---

# SAIO data quality audit · 2026-12-19

Reviewed 18–19 December 2026. Changes below are relative to
[saio-2026-11-16-curation](https://github.com/PaulRegular/saio/releases/tag/saio-2026-11-16-curation).
The [December release](https://github.com/PaulRegular/saio/releases/tag/saio-2026-12-19-audit) keeps the same five-table format. Previous releases remain available.

## What changed

The same 267 stock records and 297 assessment IDs remain. Records for
20 assessments changed. The five tables retain their existing columns.
The data contain 5,803 assumption records, 4,728,883 inputs
(+1,644) and 5,761,222 outputs (+300).

### Changes that may affect analyses

- **US flounders** — The earlier correction to summer flounder (2018)
  and Georges Bank winter flounder (2022 VPA) restores the intended year
  and age positions. Comparing the released summer flounder data with
  SAW tables reproduced 2,237 discrepancies, including affected totals.
  The corrected series pass the same checks.
- **3NO cod (2021)** — A second reading of 1,857 scanned cells corrected
  32 catches, nine catch weights and one spring survey value. The 1972
  age-7 catch is 5,883 thousand fish, previously recorded as 88 thousand.
- **Northeast Arctic saithe (2026)** — The previous import interchanged
  point estimates and lower bounds for SSB, total biomass and Fbar in all
  66 years from 1960 through 2025. All 198 corrections agree with the
  native assessment. Recruitment and the forecast are unchanged.
- **Northern rockfish (Bering Sea and Aleutian Islands, 2023)** — Rechecked
  1,140 age proportions and corrected one fishery and six survey cells.
  Source rounding is preserved.
- **Northern cod (2025)** — Removed the 2004 survey biomass from the input
  series because the assessment explicitly excludes it. Restored region
  and season on 240 stock weights and corrected capelin citations.
- **Southern Gulf cod (2019)** — Restored 20 survey weights and two biomass
  totals from 1980 and 1985.
- **3LNO American plaice (2021)** — The Canadian survey indices were labelled
  fish per tow. Matching 190 overlapping cells to Tables 14 and 18 supports
  millions of fish. This is an inferred unit for 610 records. The Spanish
  survey remains in fish per tow. No numerical rescaling was applied.
- **4X5Y haddock (2016)** — Ten terminal abundance parameters in Table 11
  are reported before bias adjustment. Thousands of fish is inferred from
  the cohort scale. Estimates and standard errors are unchanged.
- **Weights** — Corrected the basis label for 11,684 values reported in
  grams per fish. These cover Eastern Bering Sea yellowfin sole (2024),
  Bering Sea and Aleutian Islands Pacific ocean perch (2024), Icelandic
  haddock (2025 and 2026) and Baltic sprat (2026). The numbers stay in grams.
- **Chilipepper (2025)** — Added 300 reported age-35 natural mortality
  values, covering two sexes from 1875 to 2024. Total mortality at that age
  is blank in the source and remains unavailable.
- **British Columbia petrale sole (2024)** — The earlier update added
  1,623 input records. The base-M component inputs and the combined
  assessment summaries describe different levels of the assessment.

### Source warnings and citations

**Do not use the 2026 greater silver smelt stock numbers for ICES 5.b and
6.a as population abundance.** All 517 values in Table 6.4.15 duplicate
the catches in Table 6.3.5. SAIO keeps the published entries and adds a
warning to each row. The [source review](source_reviews/ices_greater_silver_smelt_5b6a.md)
explains the conflict with reported recruitment.

Corrected page references for greater silver smelt, 3M redfish (2024),
Gulf of Alaska Pacific ocean perch (2023) and New Zealand red gurnard
(GUR 3, 2022). Red gurnard compositions use a shared denominator for females
and males. Their separate observation IDs are preserved.

## How the checks were done

The [validation guide](VALIDATION.md) describes the checks. The
[review register](validation.csv) records the source evidence and remaining
gaps by assessment. Coverage ranges from individual published cells to
complete native age matrices. An entry does not certify every value.
The first 118 assessment reviews cover 115 stocks. Screening all 297
assessments led to three further targeted entries for northern rockfish,
silver smelt and red gurnard.

Structural validation passed for all five tables. The final numerical
screen flagged 24 of 297 assessments for review. All remaining flags concern
source discrepancies, rounding, coverage or differences in definition.
No contradictory gram and kilogram labels, invalid standard errors or
reversed interval bounds remained in the checks.

The data comparison used verified release archives and record checksums grouped
by assessment ID. The stock table was unchanged. Three assessments already
had changes at the start of the audit. The audit changed 17 more.

### Exceptions retained after checking the reports

These checks concern the flagged observations only. The original values are
preserved. Check the denominators and sampling design before using them.

| Series | Finding |
|---|---|
| Atlantic striped bass (2018) | The 2017 DE 30 Trawl proportions total 1.105 in the report. |
| Gulf vermilion snapper (2020) | SEDAR 67 Appendix A gives the same CM_W vector for 2003 and 2004 with different sample sizes. |
| Eastern Bering Sea yellowfin sole (2024) | The 2023 fishery composition repeats the 2022 sample. |
| Western and eastern tarakihi (2026) | FAR 2026/23 and 2026/44 reproduce the flagged totals. The 2008 Bay of Plenty vector totals 1.9999 despite a combined-sex label. |
| Kahawai (2021) and blue cod (2019) | FAR 2022/54 Appendix 4 has five short sums. FAR 2020/14 Table 3.9 skips 35 cm and the 2010 recreational composition totals 0.927152. |
| South Atlantic gag (2021) | SEDAR 71 WP04 Table 5 has eight short sums. The published 1990 cells account for 22 of 25 fish. The cause remains unclear. |
| Northern anchovy (2021) | Two compositions in `anchovy2021.dat` sum below one. The 2015 length row carries a negative fleet code. |
| Alaska sablefish (2024) and Gulf of Alaska rougheye and blackspotted rockfish (2023) | Eight historical Japanese sample vectors match the native sablefish data. Twelve rockfish length vectors match SAFE Table 13-9, including totals near one half. |
| US butterfish (2024) | Totals from 0.99 to 1.01 match Table 4 at published precision. |
| Icelandic cod and summer-spawning herring (2026) | Cod totals differ by the ages included. Herring age-2 N and recruitment differ in the published series themselves. |
| Sandeel Areas 1r and 4 | Six precise Fbar values fall outside rounded limits by less than 0.005. |

The register also records individual missing age cells and limits on source
access. Missing values were not replaced with zeros or interpolated estimates.

<details>
<summary>Assessment IDs with changed records</summary>

```text
afsc_pop_bsai_2024
afsc_yellowfin_sole_ebs_2024
dfo_cod_2j3kl_2025
dfo_cod_4t4vn_2019
dfo_haddock_4x5y_2016
dfo_petrale_bc_2024
ices_greater_silver_smelt_5b6a_2026
ices_haddock_iceland_2025
ices_haddock_iceland_2026
ices_saithe_northeast_arctic_2026
ices_sprat_baltic_2026
mpi_red_gurnard_gur3_2022
nafo_american_plaice_3lno_2021
nafo_cod_3no_2021
nafo_redfish_3m_2024
nefsc_summer_flounder_2018
nefsc_winter_flounder_gb_2022_vpa
noaa_chilipepper_2025
noaa_goa_pop_2023
noaa_northern_rockfish_bsai_2023
```

</details>

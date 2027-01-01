# Western and Central Pacific bigeye tuna

**Reviewed:** 2027-01-01
**Discovery cross-reference:** NOAA Stock SMART 11684
**Assessment unit:** WCPFC Western and Central Pacific bigeye tuna (*Thunnus obesus*)
**Curation:** Partial source import for the 2023 assessment; no age-specific catch reconstruction was added.

## Identity and current assessment

Stock SMART lists the unit as Western and Central Pacific bigeye tuna and its latest row is assessment 13363 (2023, data through 2021; SWFSC/PIFSC). It is distinct from the Atlantic bigeye candidate NOAA:10169 and the Eastern Pacific bigeye assessment NOAA:11685. The unit is linked internally as `wcpfc_wcpo_bigeye`.

The 2023 WCPFC assessment is the latest assessment accepted for stock-status advice: SC19 accepted its nine-region structure and unweighted 54-model uncertainty grid. The full report covers 1952–2021 and describes 41 fisheries (32 extraction and nine index fisheries), quarterly time steps, and 40 quarterly age classes including a plus group. A more recent 2026 assessment was reviewed at SC22, but the Committee did not reach consensus on its uncertainty grid. The 2026 report and data papers are retained as newer source material; they do not replace the 2023 assessment as the last accepted basis for advice.

## Inputs and outputs located

- **Catch and effort:** The native MFCL input has 6,335 extraction catch records across 32 fisheries, quarterly from 1952–2021. The assessment report identifies longline catch in fish numbers and other extraction catch in metric tonnes. Non-negative effort values are retained with fleet-specific units; negative `-1` codes are omitted.
- **Size compositions:** The pinned SPC TAF input has 96,235 length-frequency rows from 1965–2021 and 707,200 weight-frequency rows from 1952–2021, covering 18 and 24 fisheries respectively. Length classes are 95 two-centimetre bins (10–12 through 198–200 cm); weight classes are 200 one-kilogram bins (0–1 through 199–200 kg). Extraction frequencies are weighted by catch and index-fishery frequencies by standardized CPUE. The TAF exports do not provide a separate unweighted sample size, so the native frequency values are preserved without normalization and sample size is left blank.
- **Age data:** The native `bet.age_length` input and TAF `otoliths.csv` expose 1,010 conditional age-at-length observations. They span 14 sampled years from 1990–2018, four quarters, and eight of nine regions. These samples inform growth; they are not marginal catch-at-age or abundance observations. No catch-at-age reconstruction or pooling across unsampled strata was added.
- **Abundance indices:** The assessment provides 2,520 quarterly standardized longline CPUE observations (nine regions, 1952–2021). They are aggregate relative-abundance indices, not age-specific indices. TAF stores the index as catch divided by effort and 1e6. The native `cpue_penalty` field is preserved as an unresolved observation weight; it is not labelled a CV or standard error.
- **Tagging and biology:** TAF exposes 11,210 tag-release length-frequency rows and 2,892 recapture records. The report describes a negative-binomial tagging likelihood. The fitted biology output provides length, weight, maturity and Lorenzen natural mortality at age; these are model-derived surfaces, not independent observed biological inputs. The reported spawning-potential biomass is retained as a distinct metric and not relabelled conventional SSB.
- **Outputs:** The pinned diagnostic output provides 100,800 numbers-at-age rows, 28,000 annual F-at-age rows, fitted age-specific M and biology, regional spawning-potential biomass, annual recruitment/biomass/catch summaries, predicted extraction catches, and fitted CPUE indices. Point estimates have no standard errors or confidence intervals in the export. The official advice was based on a 54-model grid; these diagnostic outputs are not a substitute for its distribution or uncertainty.

## Advice grid checked on 1 January 2027

The [SPC 2023 grid](https://github.com/PacificCommunity/ofp-sam-bet-2023-grid/tree/9a1f2752f8a0b3102401cfca951d0cad78878fb1) documents 54 combinations of tag mixing, size and age data weights, and steepness. The grid has two distinct summaries.

- `notes/median_sb_time_series.csv` contains 70 annual medians of whole-stock spawning potential from 1952 to 2021. Figure 64, all regions, shows this series in thousands of tonnes. The CSV is in metric tonnes. The 2021 median is 657,472.85 t and the diagnostic fit gives 768,677.675 t. The scenario `54-model grid median` identifies the first series. No numerical annual grid limits accompany it.
- `notes/estimation_uncertainty.csv` supplies the mean, median, minimum, 10th and 90th percentiles, and maximum for three ratios. The SPC calculation draws 1,000 values for each model using the reported parameter estimates and standard errors. Depletion uses log-scale draws, exponentiated before summary. The other two ratios use natural-scale draws. All 18 values reproduce the lower block of Table 5 on page 82 at its printed precision. Store the statistics separately with a named period and leave year, SE and interval fields blank.

Recent spawning potential covers 2018–2021. For depletion the denominator is spawning potential in the absence of fishing. Pages 42–43 give 2012–2021 for the denominator, while Table 4 gives 2011–2020. Retain SPC’s ratio without choosing either window or substituting virgin SB. The other spawning ratio uses spawning potential at MSY. Both preserve the source definition of spawning potential.

The methods, Table 4 and the SC19 outcomes text on page 17 give 2017–2020 for recent fishing mortality. The Table BET-02 caption in the outcomes instead gives 2018–2021. Use the specific 2017–2020 definition for F relative to FMSY and retain the published values.

[Source manifest](../provenance/wcpfc_wcpo_bigeye_2023/sources.csv) and [source test](../tests/test_wcpfc_bigeye_2023_grid.R). The grid files are cached under `source_cache/wcpfc_wcpo_bigeye/wcpfc_wcpo_bigeye_2023/grid/`. The source calculation script is archived as documentation. The importer reads only the published results.

## Screen decision

**Eligible for source curation.** The available assessment sources support import of the native catch, effort, size-frequency, conditional age-at-length, CPUE, tagging, and diagnostic output tables. They do not provide an observed marginal catch-at-age series or age-specific abundance index. Conditional age-at-length samples are retained in their original role and have not been converted into catch-at-age.

The assessment remains partial. Model-specific likelihood settings, annual grid limits and diagnostic age-specific uncertainty remain unresolved.

## Sources and cache

The diagnostic and report cache is `source_cache/wcpfc_wcpo_bigeye/noaa_wcpfc_bigeye_2026/`. `sources.csv` records retrieval dates, URLs, byte counts, SHA-256 hashes, and the SPC repository revision. The pinned SPC diagnostic repository is `81fc412ad1f36416f78f84ef6bd2d5dff68d14c8`.

- [2023 WCPFC assessment report](https://meetings.wcpfc.int/node/19353) and [SC19 outcomes](https://meetings.wcpfc.int/system/files/2024-07/SC19%20Outcomes%20Document%20%2828Nov2923%29-Att%201%2C7%20fixed_0.pdf)
- [SPC 2023 diagnostic model and TAF data](https://github.com/PacificCommunity/ofp-sam-bet-2023-diagnostic/tree/81fc412ad1f36416f78f84ef6bd2d5dff68d14c8)
- [2026 WCPFC assessment report](https://meetings.wcpfc.int/node/33590), [background inputs](https://meetings.wcpfc.int/taxonomy/term/2845?order=field_doc_symbol&sort=desc), [age-at-length data paper](https://meetings.wcpfc.int/file/21268/download), and [SC22 outcome summary](https://www.wcpfc.int/node/244)

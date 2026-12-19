# British Columbia petrale sole

## 2024 assessment and source correction, 2026-12-18

`dfo_petrale_bc_2024` is the selected detailed assessment for the coastwide
BC stock. It is current and applied. All three completeness fields remain
partial. The previous source search recovered only the advice summary and a
public posterior subset. The detailed report and a base-M supplement have
now been located. The 2024 assessment year, final 2023 catches and January
2024 biomass boundary are unchanged.

The stock is one coastwide Canadian catalogue exception in the Northeast
Pacific. Neither `Master.csv` nor the PLOS metadata at Charbonneau revision
`7e4daca3cbfc14ce7fa0b28ed824eebe7113249b` contains a petrale/Eopsetta match.
No catalogue identifier was invented.

## Official assessment

The coastwide 2024 assessment is documented in
[Science Advisory Report 2025/002](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4127961x.pdf).
It uses a two-sex Stock Synthesis catch-at-age model: catches for 1938–2023,
three synoptic survey indices for 2003–2023, and fishery/survey age compositions
for 2004–2019. The official result is an ensemble with fixed M of 0.154, 0.124
and 0.184, weighted 50%, 25% and 25%, respectively. A single base-M fit would
be a component approximation, not the official ensemble.

[Mazur et al., Research Document 2026/068](https://publications.gc.ca/collections/collection_2026/mpo-dfo/fs70-5/Fs70-5-2026-068-eng.pdf)
describes the 2024 assessment in sections 2.1–2.3. Appendix E, p. 138,
directs readers to Zenodo for the model files.
[Mazur's supplement](https://doi.org/10.5281/zenodo.17236771) describes
the BC assessment as 2025, the publication year of SAR 2025/002.
Its E.1 control and E.2 data cover the years, fleet, three surveys, two sexes,
age bins, fixed growth parameters, maturity and base M reported for the
2024 assessment. The 2019–2023 catches average 629.656 t and range from
485.190 to 769.314 t, matching the report's rounded 630 and 485–769 t.
The detailed report also gives the same January 2024 biomass and BMSY
intervals as the advisory report. The starter file header identifies SS3
3.30.18.00. The actual production executable remains unverified.

## Native base-M inputs

The [recovery script](../scripts/dfo_petrale_bc/recover_bc_petrale_2024.R)
reads the five-table assessment subset left by the original
[posterior importer](../scripts/dfo_petrale_bc/069_import_bc_petrale_2024.R).
It returns a replacement subset and preserves all original outputs. The
pinned DOCX stores one line per paragraph. Preserve the tab separators to
recover the numerical columns. The importer checks the file fingerprint,
years, dimensions, age bins, sex codes and row sums before updating the record.

- The annual fishery has 86 tonnage observations in 1938–2023. Preserve
  its separate native catch_se field. The fishery timing code is −1.
- The 32 survey biomass observations in tonnes retain their supplied log
  SDs. QCS uses month 7. HS and WCVI use month 6. The survey timing
  fraction is (month − 1) / 12. The control floats each survey's q and
  estimates additional uncertainty.
- Seven commercial and 24 survey compositions have native month 6.
  The QCS composition and biomass months therefore differ. Each row
  has 22 observed age bins for each sex. The 44 entries sum jointly to
  one within 0.000002. Retain zeros, original sample sizes, partition
  code 0 and ageing-error code 1. Do not normalize the sexes separately.
- The 23 ageing-error SDs correspond to true ages 0–22. The source mean
  row uses −1 flags. Recruitment is at age 0 and the observed age bins
  run from 1 to 22+. The fishery and survey selectivity settings use
  SS3 age pattern 20 with male offsets.
- Growth, maturity, bias adjustment, recruitment and fishing parameters
  are documented in assumptions. Negative phases fix biological parameters
  despite a generic comment in the file. Base M is 0.154286 per year for
  each sex. Keep the published component scalars at their reported precision.
  No empirical weight matrix, stock-wide age numbers or age-specific
  abundance indices have been manufactured from these observations.

## Recovered numerical output

The [gftrends repository](https://github.com/pbs-assess/gftrends/tree/7f1c59b8cc3895a3477204ac16da6cf15e2466c6)
provides `data-raw/petrale-sole-bc-mcmc-2024.rds` and its processing script.
The cached object has 174,000 rows: **2,000 complete posterior SSB trajectories
for 1938–2024**, with corresponding BMSY and reference points. There are no
duplicate draw/year cells, and all biomass values are finite and positive.
The script extracts `SSB_1938` through `SSB_2024` from medium-, low- and high-M
nuisance-posterior CSVs, joins BMSY by draw and downsamples to 2,000 draws.
The underlying CSVs are not included in the inspected public tree.

| Quantity | Cached 2.5% | Cached median | Cached 97.5% | Official report 2.5% / median / 97.5% |
|---|---:|---:|---:|---|
| Female SSB in 2024 (t) | 10,512.47 | 17,274.80 | 28,107.54 | 10,830 / 17,330 / 27,977 |
| BMSY (t) | 2,798.42 | 5,729.49 | 8,342.80 | 2,793 / 5,704 / 8,323 |

These are close, but not identical, summaries. Downsampling is documented.
The `hdiAnalysis` repository at
`0d0e0c0910fddaf1636b4471299acd4e409d6ef3` provides an independent larger
relative-biomass object (27,995 draws for 1938–2023). Its accompanying report
records the authors' intended mixture: 14,000 medium-M draws and 7,000 each
from low/high M, with five missing BMSY values. This corroborates mixture
intent, but does not identify component membership in the 2,000-draw gftrends
subset. Do not reweight it again or label its summaries as exact published quantiles.
The 2024 state is the assessment boundary after catches through 2023, not an
additional observed catch year.

The canonical outputs contain 87 annual SSB medians with equal-tail 95%
credible limits, calculated with R's default type-7 quantiles. Standard errors
remain missing. The exact published 2024 SSB is retained separately as
`published_terminal_SSB`, alongside Table 1 BMSY and FMSY. Reference-point
rows use 2024 to identify the assessment boundary, not an annual varying
reference-point series. No N, F-at-age, estimated M or recruitment outputs
were invented.

## Remaining gaps and provenance

The supplement covers the base-M component only. Separate low- and high-M
control files, full posterior membership by component and annual age-specific
N, F and recruitment estimates remain unresolved. The public repository
[pbs-assess/petrale](https://github.com/pbs-assess/petrale/tree/fc214bd26288dd98633d3e6b2c0c7f1bddca5db0)
contains environmental analyses. Preserve the original
[posterior source manifest](../provenance/dfo_petrale_bc/sources.csv) and the
[preflight inventory](../provenance/dfo_petrale_bc_2024_preflight/sources.csv).

The [additional source manifest](../provenance/dfo_petrale_bc_2024/sources.csv)
uses cache folder `source_cache/dfo_petrale_bc/dfo_petrale_bc_2024/`.
The report was inspected through the indexed public text. Direct downloads
returned HTML during this review, so only the verified Zenodo supplement
is cached for the input recovery. The
[source checks](../tests/test_bc_petrale_source.R) compare the working
tables to the native archive when available and retain the posterior
and published uncertainty checks.

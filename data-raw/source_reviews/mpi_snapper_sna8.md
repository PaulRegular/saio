# Snapper in SNA 8 — 2024 assessment

SAIO stock `mpi_snapper_sna8`. Assessment `mpi_snapper_sna8_2024`.

## Stock unit and current assessment

The current management stock is SNA 8, covering the west coast of New Zealand's North Island. The 2025 Fisheries Assessment Plenary identifies 2024 as the most recent assessment year. FAR 2024/49 documents the 2024 production assessment, updated with catch, composition, CPUE, and Kaharoa survey data. The Stock Synthesis model labels the 2022/23 fishing year as model year 2023. The terminal model year for catch and current status is 2024 (2023/24).

The assessment contains several fisheries and sampling strata, including north and south areas. These are observation and model dimensions within SNA 8, not additional stock records.

## Recoverable inputs

- **Commercial catch and age composition:** FAR 2024/49 Tables 3 and 4 summarize 27 single-trawl (BT) and 18 bottom-pair-trawl (BPT) age-composition observations. Appendix 4 Tables A6 and A7 report six of these samples as re-aged proportions and CVs. The model also uses commercial and recreational catch histories. Composition proportions are distinct from catch numbers-at-age.
- **Survey abundance:** FAR 2024/49 Table 5 reports Kaharoa trawl survey abundance estimates for ages 1+ through 4+ (model ages 2–5), in thousands of fish. Figures 23 and 36 show the age-specific time series and uncertainty. The November 2022 survey is assigned to model year 2023.
- **Other abundance data:** The assessment includes BT and BPT CPUE series and two absolute biomass estimates from 1990 and 2002 tagging programmes.
- **Weights and growth:** The assessment fixes a length-weight relationship and three time-block growth parameter sets. FAR 2024/50 reports mean weight-at-age and CVs for selected 2022–23 sampled fisheries; it does not publish a complete annual weight-at-age surface for all assessment fisheries.
- **Maturity:** The Base Case fixes a length-based logistic ogive with L50 = 35 cm, L5 = 26 cm, and L95 = 44 cm. The assessment does not tabulate a fixed age-based maturity vector.
- **Mortality and timing:** Natural mortality is fixed at 0.075 per year. The model uses an annual 1 October–30 September year, with October–January and February–September seasons. Spawning occurs at the start of the year. Surveys are conducted in November, but a single within-year survey fraction is not stated.

## Reported outputs and limits

FAR 2024/49 Table 10 reports the Base_Frec median 2023–24 spawning biomass as 49,830 t (95% interval 39,807–62,665), and F2024/FSB40% as 0.999 (95% interval 0.814–1.204). It also reports the probability that current F is below FSB40%, target yield, and vulnerable biomass. Annual SSB and F trajectories are plotted, but complete annual numerical N-at-age, F-at-age, M-at-age, recruitment, and SSB series are not tabulated in this source.

The 2024 assessment and 2025 Plenary are documented below. Complete year-specific survey CVs and biological surfaces remain unresolved. Native Stock Synthesis input and output files have not yet been located.

## Database import

The partial canonical import records the assessment's 1931–2024 model catch history in tonnes for five fleets from Table A3. These are model catch inputs and include historical apportionments or reconstructions. They should not all be read as observed landings. It also records all 27 combined single-trawl CPUE values listed in Table A2, with the source 95% limits in row notes. Table 7 reports 26 likelihood observations, so the status of the additional listed row remains unresolved.

Table 5's nine Kaharoa survey observations are recorded for model ages 2–5 in thousands of fish. Survey calendar years are mapped to the report's model years. Numerical age-specific CVs are not tabulated. The import preserves the 2022–23 north bottom-trawl age composition from FAR 2024/50 Appendix 5 as proportions, with the reported bootstrap CV and `n` fields kept separate from assessment effective sample sizes. The >29 group is represented at age 30. This is a composition sample. Historical records from Appendix 4 are described below.

FAR 2024/50 Appendix 8's empirical north bottom-trawl sampled-landings weights-at-age and bootstrap CVs are recorded separately. They describe the sampled catch and are not substituted for the assessment's fixed length-weight relationship or time-varying growth assumptions. The database also records the reported fixed natural mortality, growth, maturity, recruitment, likelihood and timing assumptions.

Five Base_Frec values from Table 10 are imported: current spawning biomass and its 95% interval, F relative to FSB40% and its interval, the probability that F is below FSB40%, target yield and its interval, and MPD vulnerable biomass. No uncertainty is assigned where the report does not provide it. The assessment does not tabulate full annual population arrays. Unresolved inputs include 38 of 45 commercial age samples, BPT CPUE, annual survey CVs and tagging length compositions. The recreational length observations informed the fixed selectivity settings and were excluded from the final estimation procedure. Assessment input and output completeness therefore remain partial. The annual population trajectories are shown graphically but are not tabulated as complete numerical series.

## Re-aged trawl catches and tag biomass

The [importer](../scripts/mpi_snapper_sna8/577_import_mpi_snapper_sna8_2024.R)
reads the original report through the [supplement](../scripts/mpi_snapper_sna8/reaged_and_tagging.R).
FAR 2024/49 section 3.4 and Appendix 4 link the early commercial samples
to a revised age interpretation. Fishery samples were weighted by estimated
numbers landed. The 1974/75 BPT otoliths had been re-aged in 2005. The
remaining five samples were selected for re-ageing in 2021. Do not mix
these data with earlier age readings of the same otoliths.

Tables 3 and 4 identify model years and seasons. Table A4 gives whole-sample
otolith counts, numbers of landings and landed weight. These are retained
in the row notes. No per-age sample size was supplied. In 1975/76, Table 3
lists four BT landings while Table A4 lists three for the re-aged sample.
Do not use either count as an effective sample size. Tables A6 and A7
identify gear and SNA 8. A finer spatial assignment was not inferred.

| Gear | Model year | Season | Sum of printed proportions | Sum for ages 30–65 | Reported CVs |
|---|---:|---|---:|---:|---:|
| BT | 1975 | Spring | 0.9999 | 0.0770 | 44 |
| BT | 1976 | Spring | 0.9997 | 0.0449 | 32 |
| BPT | 1975 | Spring | 1.0001 | 0.1034 | 43 |
| BPT | 1976 | Spring | 1.0000 | 0.1046 | 41 |
| BPT | 1978 | Summer | 1.0002 | 0.0797 | 39 |
| BPT | 1979 | Spring and summer | 1.0001 | 0.0417 | 48 |

The [source test](../tests/test_mpi_snapper_sna8_source.R) checks all six
column totals, their 30+ tails, CV counts and sums, and selected age cells.
The 390 reported proportions and 247 CVs remain at ages 1–65, before the
model's 30+ grouping. Keep printed zeros and rounding. The commercial
samples sum to within 0.0003 of one. A blank CV is missing, including BPT
age 31 in 1975/76 with a printed proportion of 0.0053. Do not aggregate
the individual CVs to obtain a 30+ CV without joint uncertainty information.

Section 3.6 reports absolute tagging biomass of 9,505 t in 1990 and
10,442 t in 2002 for fish aged three years and older. Table 7 confirms
these observation years and CVs of 0.18 and 0.12. The selectivity
discussion in section 4.2 mentions 1994, conflicting with section 3.6,
Table 7 and Figure 35. Use 1990. The model uses knife-edge selection
from age three, fixed catchability of 1.0 and lognormal error. Store
the two measurements as aggregate indices with the age threshold in
the notes. They are distinct from spawning biomass.

## Source files

The three cached PDFs and their URLs, retrieval dates, and SHA-256 checksums are listed in data-raw/provenance/mpi_snapper_sna8_2024/sources.csv. The cache uses the official FAR 2024/49 assessment, FAR 2024/50 age-composition report, and the May 2025 SNA 8 Plenary.

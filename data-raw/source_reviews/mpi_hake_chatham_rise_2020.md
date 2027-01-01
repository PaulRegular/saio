# Chatham Rise hake (HAK 4 and part of HAK 1)

Updated 2027-01-01 from English-language Fisheries New Zealand reports.

The May 2026 Plenary, Hake section 4.2, still reports the 2020 assessment
for all of HAK 4 and the Chatham Rise portion of HAK 1 north of Otago
Peninsula. This is distinct from the Sub-Antarctic HAK 1 and West Coast
South Island HAK 7 stocks already in SAIO. FAR 2021/22 documents the
current assessment. The 2026 catch-at-age update is a monitoring report.

## Verified source coverage

- FAR 2021/22 Tables 2 and 7 report the January core-trawl biomass indices
  and sampling CVs and the east and west fishery catches in tonnes. The
  terminal model year (2020) uses an assumed catch of 436 t based on recent
  catches and a survey observation from January 2020. Model years run
  September to August and are labelled by the year in which they end.
- The CASAL 2.30 base case pools the sexes, models ages 1–30+, and uses
  survey and east/west fishery age proportions. No CPUE series is used in
  the base case. Tables 1, 5 and 6 document fixed annual M of 0.19, the
  growth, length–weight and maturity relationships, the annual schedule,
  and effective sample sizes. The model places the survey after all
  mortality in the first time step, which includes 0.42 of annual natural
  mortality and all fishing mortality. This is a model setting rather than
  a fractional calendar sampling date.
- FAR 2021/15 Table 7 gives expanded January 2020 survey numbers-at-age
  and CVs by sex. FAR 2019/12 gives corresponding values for 2018. The
  historical fitted age proportions are shown in figures. The full
  numerical commercial and survey age arrays and native CASAL files were
  not located in the reviewed public sources.
- FAR 2021/22 Table 10 reports base-case terminal spawning biomass of
  18,150 t, with a 95% Bayesian credible interval of 13,204–27,258 t.
  The report plots historical biomass, relative year-class strength and
  exploitation. Annual official N and F at age were not located as
  numerical tables.

## Recovery of the 2020 base run

The [importer](../scripts/mpi_hake_chatham_rise/import_2020.R) reads the
published tables from the cached English report. The [source test](../tests/test_mpi_hake_chatham_rise_2020.R)
checks catches, survey indices, selected age bars and spawning biomass.
The primary records are `mpi_hake_chatham_rise` and `mpi_hake_chatham_rise_2020`.

- Table 7 uses 2016–2019 means for terminal catches. Keep the printed west
  and east figures of 286 and 150 t. Table 2 includes an earlier vessel in
  1989. Table 4 selects Tangaroa from 1992, and 2015, 2017 and 2019 have
  no survey. Table 6 and Figure B1 also show 1990 age information outside
  the Table 4 selection. Retain the Table 6 sample sizes with this caveat.
- Table 1 prints combined maturity only at ages 2–13. Retain those values
  and the published growth and weight relationships. No extrapolation was
  used to populate additional maturity or weight cells.
- Figures B1, B3 and B6 display black observed bars and superimposed
  coloured fits. Age 19+ in the observations differs from 30+ in model
  states (discussion p. 31). Include only visible bar tips with no fit
  line across the endpoint. At a 144 dpi rendering, the vertical stems
  extend by about half a stroke width beyond the plotted point. Use the
  centre of the end cap. Typical reading precision is 0.01–0.02 in number
  proportion. These are partial compositions across 54 panels. A blank
  cannot establish absence and each panel must retain its original scale.
  Table 6 lists the initial and adjusted sizes in the assumptions.
- For a check only, pool printed male and female survey numbers at each
  age in Table 7 of FAR 2019/12 and FAR 2021/15. The 2018 age-8 count of
  40,162 among 280,224 gives 0.143. The 2020 age-8 count of 33,990 among
  182,795 gives 0.186. The corresponding plotted values are about 0.14
  and 0.19. The latter survey table also includes age 2. No survey
  expansion was substituted for the observed base-run proportions.
- The historical black SSB curve agrees across Figures 17 and 18 and
  ends within 300 t of the published 2020 median. Digitize the historical
  segment through 2019 only. Use Table 10 for the 2020 point and limits.
  The historical shading is left unassigned as the captions do not
  specify its interval definition. Table 13 supplies the three current
  status probabilities. No forecast values are in the historical series.

## Sources

- [May 2026 Fisheries Assessment Plenary, Volume 1](https://fs.fish.govt.nz/Page.aspx?dk=26241&pk=113), Hake section 4.2.
- [Holmes 2021, FAR 2021/22](https://fs.fish.govt.nz/Doc/24883/FAR-2021-22-Chatham-Rise-Hake-Stock-Assessment-2019-20-4132.pdf.ashx), production assessment.
- [Saunders et al., FAR 2021/15](https://www.mpi.govt.nz/dmsdocument/44803/direct), 2020 survey ages and historical figures.
- [FAR 2019/12](https://www.mpi.govt.nz/dmsdocument/34305/direct), 2018 survey ages.
- [FAR 2026/45](https://www.mpi.govt.nz/dmsdocument/72980/sitemap), later monitoring data.

The cached Plenary and assessment PDFs are listed in the
[provenance manifest](../provenance/mpi_hake_chatham_rise/sources.csv).

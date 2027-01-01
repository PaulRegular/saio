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
- Annual companion reports provide commercial and survey estimates
  by sex. The pooled model observations are only partly readable. Native
  CASAL inputs and the full numerical age arrays remain unresolved.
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
- For a comparison, pool printed male and female survey numbers at each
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

## Annual companion estimates

The [companion importer](../scripts/mpi_hake_chatham_rise/age_sources.R)
reads numerical tables from 12 English reports. These are expanded catch
or survey estimates by sex, supporting the original pooled observations.
They do not represent additional independent samples. Each observation
ID beginning with `HAK4_` distinguishes the series, year and sex. Do
not add these values to the pooled figure readings.

- Commercial trawls are split at 178.1° E (FAR 2021/22 section 2.4).
  Sampling spans October–April. The year is the year ending that period.
  These numbers describe the sampled fishery and differ from the model's
  September–August catch in tonnes. Table 2 in FAR 2010/30, 2012/03,
  2013/19, 2015/58 and 2017/41 covers West in 2009, 2010, 2011, 2014
  and 2016 respectively. FAR 2017/21 Table 2 covers East in 2015.
  The 2007 Area 404 and 2008 west-deep estimates in FAR 2008/60 and
  2009/41 cover narrower areas. Use the later consolidated figures for
  these years. Where a table also includes the Sub-Antarctic, read only
  the left block and stop at its last printed age.
- The January Tangaroa series uses only the 200–800 m core strata.
  Table 7 of FAR 2008/60, 2009/41, 2010/30, 2012/03, 2013/19,
  2014/06 and 2014/39 covers 2008–14. FAR 2017/21 Table 8 covers
  2016. FAR 2019/12 and 2021/15 Table 7 cover 2018 and 2020.
- Retain the 616 printed numbers at age and 508 reported CVs as ratios.
  The table headings give no numerical multiplier. Keep the printed
  scale and distinguish the survey estimates from absolute abundance.
  A dash or absent age is missing. Keep a printed zero even when a
  nonzero CV accompanies it (2020 survey male age 23, CV 14.81).
  The 2013 survey skips ages 21–22. The 2018 table includes 518 females
  at age 26. Annual weighted CVs in FAR 2019/12 Table 1 are distinct
  from sex-specific cell CVs. Some exceed the 30% criterion described
  in the assessment, including 34.3% for West in 2011. Use the explicit
  panel selection in FAR 2021/22 Table 6 and Appendix B.

For the remaining 22 commercial and 16 survey panels, use the positive
bars in FAR 2019/12 Figures A1, A2 and A5 (PDF pp. 39–41 and 48–50).
The assessment cites this source for the historical ages. Omit the 1989
survey. Male and female panels use the same vertical scale. The vector
fills have age centres 7.38 points apart, starting near 111.6 and 325.95
points. Divide each bar height by its panel axis span and multiply by
the labelled maximum (West 0.20, East 0.14 or survey 0.08 million fish).
The 698 commercial bars are proportions of both sexes combined. The 567
survey bars are scaled numbers in millions. Rounding to 0.001 retains the
available chart detail. The drawing resolution limits precision to about
0.004 in proportion and 0.002 million for survey bars. Unresolved small
bars are missing, with no zero filling or rescaling.

## Checks and limits

- The source test checks male and female column totals and CV sums for
  all 16 numerical panels and individual cells from each figure page.
  In overlapping years, the commercial chart proportions agree with
  printed numbers divided by both-sex totals to within 0.004. Reading
  survey table values as individual fish also gives close agreement in
  2008–13 and 2018. In 2014 and 2016 the chart totals are about 0.197
  and 0.309 million, while the printed numbers sum to 320,937 and
  455,065. No multiplier is inferred. Prefer the printed tables and
  exclude overlapping chart records.
- Compare ages 3 and older after combining sexes and pooling ages 19+
  for this check alone. All 20 West, 8 East and 26 survey panels have
  support. Of 286 original pooled tips, 285 have comparable cells.
  Maximum absolute discrepancies are below 0.012 for tables and 0.025
  for chart readings. The 2015 East table ends at age 17 and cannot
  resolve the plotted 19+ tip. The earlier pooled values remain intact.
  At 144 dpi, antialiasing changes whether seven borderline tips appear
  covered by a fitted line. Exclude these points consistently and keep
  the original 0.12 reading at survey age 6 in 2003, where a one-pixel
  difference can round to 0.11.
- The companion sources retain their own ages and sex definitions.
  The composition-sum screen flags 61 vectors. This reflects incomplete
  pooled bars and drawing resolution in the new series. Joint commercial
  chart sums range from 0.972 to 1.068 across the 22 panels.
  Complete pooled likelihood vectors and annual age-specific population
  estimates remain unavailable. Input and output coverage remain partial.

## Sources

- [May 2026 Fisheries Assessment Plenary, Volume 1](https://fs.fish.govt.nz/Page.aspx?dk=26241&pk=113), Hake section 4.2.
- [Holmes 2021, FAR 2021/22](https://fs.fish.govt.nz/Doc/24883/FAR-2021-22-Chatham-Rise-Hake-Stock-Assessment-2019-20-4132.pdf.ashx), production assessment.
- [Saunders et al., FAR 2021/15](https://www.mpi.govt.nz/dmsdocument/44803/direct), 2020 survey ages and historical figures.
- [FAR 2019/12](https://www.mpi.govt.nz/dmsdocument/34305/direct), 2018 survey ages.
- [FAR 2026/45](https://www.mpi.govt.nz/dmsdocument/72980/sitemap), later monitoring data.

The Plenary, assessment and all twelve companion reports are listed in the
[provenance manifest](../provenance/mpi_hake_chatham_rise/sources.csv).

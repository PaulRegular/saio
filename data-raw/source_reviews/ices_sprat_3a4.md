# North Sea, Skagerrak and Kattegat sprat (ICES spr.27.3a4)

Reviewed 2027-01-01. The [2026 advice](https://asd.ices.dk/viewAdvice/4079)
covers the unit in Division 3.a and Subarea 4, separate from Baltic sprat.
The English [HAWG report](https://backend.orbit.dtu.dk/ws/portalfiles/portal/440308463/HAWG_2026_-_Full_Report.pdf)
supplies the numerical tables missing from the public
[TAF repository](https://github.com/ices-advice/2026_spr.27.3a4/tree/51bd58e56d3d9623626b6b0a0a47028f095cc0e1/2026_spr.27.3a4_assessment).
The report is shared with the Channel sprat source cache.

## Seasonal inputs

The 2026 SMS update uses the two-season structure adopted in the 2025
benchmark. Model years 1980 to 2025 start on 1 July. S1 covers July to
December and S2 January to June of the following calendar year. Age changes
in July. Age 3 is a plus group.

- Table 11.2.2 gives 368 catches in thousands by season and age. The likelihood
  includes 359 observations. TAF ends F estimation in season 1 of the final
  year. The exact catch exclusions file is missing. Retain the whole published
  series including five zeros and the reported final S2 catches.
- Table 11.3.1 gives 318 observations on the reported survey scales.
  IBTS Q1 covers model ages 0 to 3+ in S2 from 1982. IBTS Q3 covers ages
  1 to 3+ in S1 from 1992. HERAS covers ages 1 and 2 in S1 from 2006.
  Its age-3 column is blank even though the code allows that age.
  The TAF season and survey windows are recorded in assumptions. No absolute
  number multiplier or precise observation day is inferred.
- Tables 11.2.3, 11.1.4 and 11.1.5 report seasonal catch weights in grams,
  maturity proportions and seasonal M. They omit age 0 in S1. The text
  specifies age-0 immaturity. Section 11.6.1.2 uses catch weights for stock.

## Estimates and checks

Tables 11.1.7 to 11.1.10 give annual and seasonal F, seasonal N, annual
recruitment, SSB and total biomass. Annual F has blank season and equals the
sum of seasonal F within printed precision. S1 abundance in thousands times
weight in grams times maturity summed over ages 1 to 3+ and divided by 1000
recovers July SSB in tonnes within 0.06%. [SAG 21311](https://sag.ices.dk/SAG_API/StockXmlDownload/21311)
supplies 90% limits. In 2025 SSB was 199809 t and annual Fbar at ages 1
and 2 was 1.5142312. The preliminary 2026 recruitment values differ between
the report and SAG. The historical series ends in 2025.

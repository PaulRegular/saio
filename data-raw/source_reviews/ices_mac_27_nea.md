# Northeast Atlantic mackerel

## ices_mac_27_nea_2026

The [2026 ICES advice](https://asd.ices.dk/viewAdvice/7228) uses the SAM
update described in [WGWIDE chapter 8](https://ndownloader.figshare.com/files/69495987),
section 8.7.1. The published chapter resolves the missing input arrays in
the public analysis repository. [Exact files](../provenance/ices_mac_27_nea_2026/sources.csv).

- Tables 8.7.1.1–7 give 1998–2025 catch numbers in thousands, catch and
  spawning weights in kg, annual fractions of F and M before spawning
  and fixed age schedules for maturity and M. The table headings identify
  catch and stock weights. The cross-reference to 8.7.1.3 in the catch-weight
  text is inconsistent with these headings. Catch weights in 8.7.1.2
  reproduce published annual catches within 0.08%. Ages 0 and 1 are excluded.
  The oldest group is 12+. Catches before 2000 have reduced weight.
- Table 8.7.1.8 gives annual IESSNS indices at ages 3–11 (2010, 2012–2026)
  and from age 2 in a separate series (2018–2026), both at 0.665 of the year.
  The RFID abundance index covers ages 2–11 in 2013–2024 at 0.5. Retain the
  printed index values without a scaling assumption. Steel-tag releases
  and recaptures from the earlier experiment are separate and missing.
- The triennial egg survey is an SSB index in tonnes at model time zero.
  Use the 1998–2025 assessment input, including 2,014,000 t in 2025.
  Table 8.6.1.3 gives 2,014.5 kt that year and includes two earlier surveys.
- Tables 8.7.3.2–3 give January numbers and fishing mortality at age.
  Numbers at age 2 agree exactly with recruitment in [SAG 25875](https://sag.ices.dk/SAG_API/StockXmlDownload/25875)
  in thousands. Mean F at ages 4–8 agrees to 0.0005 per year. Applying
  the printed spawning fractions, M, maturity and stock weights to N and F
  reproduces SSB within 0.2% in each year. Use SAG's 95% limits where supplied.
  The 2026 abundance and recruitment estimates are retained. The 2026
  SSB is explicitly a forecast in Table 8.7.3.1. Historical biomass stops in 2025.

Table 8.7.2.1 identifies the 2025 update and contains inconsistent interval
endpoints. Its parameter estimates were omitted. The steel-tag series, full
observation weights, error correlations and uncertainties at age remain gaps.

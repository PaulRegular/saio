# Irish Sea herring: 2026 source review

ICES stock `her.27.nirs` is herring in Division 7.a north of 52°30′N. The 2026 HAWG report describes the applied SAM assessment with terminal year 2025. This is a distinct current assessment unit from Celtic Sea herring (`her.27.irls`, south of 52°30′N) and West of Ireland herring (`her.27.6aS7bc`).

## Inputs and assumptions

The HAWG 2026 report provides detailed numerical assessment tables:

- Table 8.2.1.2 reports catch-at-age in thousands for winter-ring ages 1–8+ over 1980–2025. There is no estimate for 2009.
- Table 8.3.1 reports Irish Sea Acoustic Survey (ISAS) age-specific abundance in thousands for ages 1–8+ over 1994–2025. Table 8.3.2 gives the Irish Sea Commercial Acoustic Survey (ISSS) aggregate SSB index for 2007–2025; the report does not state an index unit or multiplier.
- Tables 8.5.1–8.5.2 provide catch and stock weights-at-age in kg. Catch weights use all catch seasons; stock weights are based on Q3 catches. The published 2009 values are means of 2008 and 2010 values at age.
- Table 8.5.3 provides annual maturity ogives for ages 1–8+ from Q3 catch samples. The published 2009 values are means of 2008 and 2010 values at age.
- Table 8.5.4 gives fixed natural mortality for all years, borrowed from North Sea herring: 0.787, 0.380, 0.353, 0.335, 0.315, 0.311, 0.304 and 0.304 for ages 1–8+.
- ISAS is conducted in late August and September. The 2025 survey ran 26 August–19 September, with remaining transects completed 7–9 October. ISSS is normally conducted in late September or early October. The exact annual sampling-time fractions used by the assessment were not found.

The source import retains the printed 2009 biology values and does not recompute them from rounded cells. Age 8 is retained as the reported 8+ group. ISAS values are stored in thousands of fish; ISSS values are kept on the reported scale because its unit is not stated. No additional scaling, missing-value imputation or numeric survey timing is applied.

The assessment uses calendar years. Tables 8.2.1.2 and 8.2.2 group catches and quarterly sampling by year. The footnote to Table 8.7.1.1 states that fishing between 1 January and spawning in September affects SSB. The April–March year belongs to Celtic Sea herring in section 6 (Table 6.1.2.2). Correcting this label leaves the 1,739 dated records in their printed years and the eight fixed M values undated.

Tables 8.5.5 and 8.5.6 (PDF pp. 447–448) give 0.90 and 0.75, respectively, at every age in every year. The second caption calls 0.75 the fraction of harvest after spawning, which cannot complement 0.90 before spawning. The stock annex identifies two constant fractions for the assessment, F and M before spawning (sections 2.2.2 and 3.1.2), and explicitly assigns 0.90 to F and 0.75 to M in the forecast (section 4.1). SAIO uses this interpretation for historical SSB, with the caption conflict recorded. These fractions are not survey sampling dates.

HAWG section 8.7.1 identifies stockassessment 0.12.0 in R 4.5.1. Section 3.1.3 of the stock annex reproduces the SAM configuration. Catch and ISAS each have separate observation variances for age 1 and ages 2–8, with a fifth variance for ISSS. Only ISAS has AR(1) observation errors across age. ISAS catchability and F each share ages 7 and 8 and separate ages 1–6. The printed `keyVarF` specifies one common F process variance, despite the accompanying prose describing age-specific variances. The production model files would resolve that discrepancy.

The latest public `ices-advice` code snapshot located is from 2024, revision `808b6c896474f7210c7f95ee4c7aef5046aaf491`, before the 2024 and 2025 configuration reviews described by HAWG. It is not used as a source of current numerical inputs. No 2026 `ices-taf` repository was found.

## Outputs and limitations

HAWG Table 8.7.1.1 reports age-1 recruitment, SSB, mean instantaneous fishing mortality (Fbar) at ages 2–4 and total catch. All 46 annual Fbar estimates and their 95% confidence limits agree with the ICES SAG source data (key 21319). SAIO records Fbar in `per year` for 1980–2025. Correcting the former `ratio` label leaves the estimates and limits unchanged. In 2025 Fbar was 0.342 per year (95% confidence interval 0.194–0.604). The 2026 forecast is excluded.

The 2025 recruitment of 157,581 thousand fish and SSB of 11,298 t also match HAWG. SAG additionally reports total biomass and landings. Recruitment, SSB and total biomass have 95% confidence intervals. Total catch and landings are identical in SAG and have no reported intervals.

Catch numbers in thousands (Table 8.2.1.2) multiplied by the corresponding weights in kg per fish (Table 8.5.1) sum to 6,345 t in 2021, about 12% below the 7,208 t reported in Table 8.7.1.1 and SAG. In 1981 the sum is about 10% above the reported total (4,814 t versus 4,377 t). The reason is unresolved. SAIO retains both the original age-specific inputs and the published totals without rescaling.

HAWG documents substantial uncertainty in acoustic scaling: estimated survey catchabilities range from 2.7 to 4.9, and fitted biomass is below direct survey biomass estimates. The assessment treats the fishery and surveys as mixed-stock observations, including Celtic Sea herring; the extent of mixing is not quantified and occurs across ages. Natural mortality is borrowed from North Sea herring rather than estimated for this stock.

## Imported database record

`ices_her_27_nirs_2026` is the current assessment record and remains partial. It contains 1,747 input rows, 18 assumption records and 276 output rows:

- Inputs include catch-at-age, both acoustic series, catch and stock weights-at-age, maturity-at-age, and fixed age-specific M.
- Outputs include recruitment, total biomass, SSB, landings, total catch and Fbar (ages 2–4).
- Fitted N-at-age and F-at-age are unavailable. The public sources also do not provide the applied fitted object, exact observation-error weights or precise annual survey timing fractions. These gaps keep the assessment, input and output completeness statuses partial.

The full HAWG report is cached in the shared Celtic Sea herring source folder. The stock annex, Irish Sea SAG pages and extracted HAWG table text are cached locally under `source_cache/ices_her_27_nirs/ices_her_27_nirs_2026/`. The source manifests record dates and checksums, including the [annex provenance](../provenance/ices_her_27_nirs_2026/sources.csv).

## Sources

- [HAWG 2026 full report, section 8 and Tables 8.2.1.2, 8.3.1–8.3.2, 8.5.1–8.5.4, 8.7.1.1](https://doi.org/10.17895/ices.pub.31424315)
- [Irish Sea herring stock annex, sections 2.2.2, 3.1.2–3.1.3 and 4.1](https://doi.org/10.17895/ices.pub.32168451)
- [ICES 2026 SAG graphs, key 21319](https://standardgraphs.ices.dk/ViewCharts.aspx?key=21319)
- [ICES 2026 SAG source data, key 21319](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=21319)
- [ICES 2027 advice](https://doi.org/10.17895/ices.advice.32133760.v1)
- [Older 2024 ICES-advice code snapshot](https://github.com/ices-advice/2024_her.27.nirs/tree/808b6c896474f7210c7f95ee4c7aef5046aaf491/2024_her.27.nirs_assessment)

The initial sources were retrieved on 2026-10-29. The stock annex was checked on 2026-12-23.

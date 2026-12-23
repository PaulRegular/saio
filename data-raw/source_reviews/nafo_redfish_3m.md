# NAFO beaked redfish in Division 3M, 2024 assessment

## Assessment and sources

The latest recoverable full age-based assessment remains the 2024 XSA for the combined beaked redfish stock (*Sebastes mentella* and *S. fasciatus*) in Division 3M. The 2024 assessment was used for advice for 2025–2026. NAFO's June 2026 Council report scheduled new 3M redfish advice for September 2026 and states that it was deferred to that meeting. As of the 2026 advice page and Council-report listings checked on 2026-11-05, no September 2026 redfish assessment report or replacement production XSA was publicly listed. The assessment applies to beaked redfish only; golden redfish (*S. norvegicus*) is excluded.

The separately listed NAFO SCR Doc. 24/032, “An update assessment of beaked redfish in Division 3M,” has no download link in the NAFO catalogue. Its expected PDF URL, `https://www.nafo.int/Portals/0/PDFs/sc/2024/scr24-032.pdf`, returned 404 when checked on 2026-11-05. A related 2026 paper, SCR Doc. 26/010, estimates a candidate biomass limit reference point using output from the 2021 assessment; it is not a new production XSA and the candidate value is not entered as an adopted reference point or as a 2026 assessment output. The 2026 catalogue also lists SCR Doc. 26/027, “Age length keys comparison for beaked redfish,” but no download link was provided and the expected PDF URL returned 404 on 2026-11-04. The available Council report provides the 2024 model summary, assumptions and short-term projection table. Cached source files and checksums are listed in `data-raw/provenance/nafo_redfish_3m_2024/sources.csv`; cached PDFs remain local-only in the ignored `source_cache/` directory.

Primary accessible sources:

- NAFO SCS Doc. 24/16, Division 3M beaked redfish assessment summary and projections: <https://www.nafo.int/Portals/0/PDFs/sc/2024/scs24-16rev.pdf>
- NAFO SCR Doc. 24/024, supporting redfish input data: <https://www.nafo.int/Portals/0/PDFs/sc/2024/scr24-024.pdf>
- NAFO SCR Doc. 24/005, Flemish Cap 2023 survey: <https://www.nafo.int/Portals/0/PDFs/sc/2024/scr24-005.pdf>
- NAFO 2024 advice for redfish in Division 3M: <https://www.nafo.int/Portals/0/PDFs/Advice/2024/red3m.pdf>
- NAFO SCS Doc. 26/12, 2026 Council status and monitoring: <https://www.nafo.int/Portals/0/PDFs/sc/2026/scs26-12.pdf>
- NAFO SCR Doc. 26/010, separate candidate reference-point analysis: <https://www.nafo.int/Portals/0/PDFs/sc/2026/scr26-010.pdf>
- NAFO 2026 stock-advice listing: <https://www.nafo.int/Science/Science-Advice/Stock-advice>
- NAFO 2026 research-document listing, including SCR Doc. 26/027: <https://www.nafo.int/Library/Science-Council/Scientific-Council-SC-SCR/ArtMID/1428/ArticleID/2233/2026-Scientific-Council-Research-SCR-Documents>

## Inputs and assumptions

The accessible sources do not provide the annual age-specific commercial catch, EU survey indices, weight-at-age or maturity-at-age matrices used in the 2024 XSA. SCR Doc. 24/024 confirms that the 2024 assessment selected a species-combined age-length key and maturity ogive pooled from 2020–2022 because 2023 survey age readings and maturity data were unavailable. This selection is recorded in the canonical assumptions. The report provides age-length summaries and plots of standardized survey abundance by age, but not the complete numerical XSA input matrices; those plots are not digitized. There is a source wording discrepancy in the historical age-length-key coverage: SCS Doc. 24/16 describes *S. mentella* keys for 1988–2017, while SCR Doc. 24/024 describes keys for 1990–2007 and 2009–2018 and a synthetic 2008 key. The documents do not provide enough numerical matrices to resolve this discrepancy or reconstruct the assessment inputs.

SCS Doc. 24/16, section 7, p. 154, row 'STACFIS Catch 2' reports the estimated beaked redfish catch for 2015–2023 in thousands of tonnes. Those values are based on species proportions in observed catch, and are preserved as a separate total-catch series; they are not a substitute for the missing age-specific catches. Combined catch and TAC values for all three redfish species are not attributed to this beaked-redfish stock.

Section 7.e on p. 158 describes the 2024 XSA. It used ages 4–19+, the EU Flemish Cap summer survey, and the documented historical natural-mortality settings. From 2015 onward the assessment used M=0.10; earlier periods included higher M assumptions, including 0.4 tuned to ages 4–6 in 2006–2010 and applied to all ages in 2009–2010. Catchability was independent of stock size and age-independent from age 16; no tapered time weights were used. Terminal survivors were not shrunk to mean F, oldest-age survivors were not shrunk, and a minimum standard error of 0.5 was imposed at the last true age.

## Outputs and completeness

Table 7.1 in SCS Doc. 24/16 reports beginning-of-year 2024–2027 SSB, yield and TAC under seven scenarios. The shared 2024 baseline values and 2025 SSB (common to all scenarios) are recorded once. Scenario-specific 2026–2027 SSB, 2025–2026 yield, and 2025–2026 TAC are recorded with their source scenario in the outputs table. The 2025–2027 SSB intervals are central 80% intervals, not 95% intervals.

The 175 historical observations are **digitized point estimates** from [SCS Doc. 24/16 Rev., Figures 7.4–7.6](https://www.nafo.int/Portals/0/PDFs/sc/2024/scs24-16rev.pdf#page=160). These are the production 2024 XSA curves for 1989–2023. Figure 7.4 plots biomass at ages 4+ (left, 0–250 kt) and abundance at ages 4+ (right, 0–1,200 million). Figure 7.5 shows female SSB (left, 0–90 kt) and Fbar at ages 6–16 (right, 0–0.7 per year). The averaging weights are unspecified. Figure 7.6 gives age-4 recruitment (0–450 million). No historical intervals or numerical age-specific state matrices were recovered.

The importer checks the report SHA-256 before reading each series' 35 vector vertices from the embedded plots. The 1988 and 2024 ticks bracket the fitted years. Each series' average agrees with its plotted horizontal mean. The full-length curves in the separate retrospective Figure 7.3 agree within 0.25 kt for biomass, 0.09 kt for SSB, 0.0006 per year for F and 0.24 million for recruitment. For abundance, a second calibration with the 200 and 1,000 million ticks checks the endpoints, trough, peak and a later year on the dotted line. No separate panel reproduces this estimate. The plotted coordinate spacing of about 0.12 graph units corresponds to roughly 0.18 kt biomass, 0.87 million total fish, 0.07 kt SSB, 0.0005 per year F and 0.32 million recruits. Rounding retains one decimal for kt, three for F and whole millions for counts. The projected SSB in Table 7.1 retains its native tonnes, distinct from the historical kt.

No accepted limit reference point exists. F0.1=0.0675 is a candidate reference point, while Fmax is considered too uncertain and is not accepted.

Assumptions, inputs and outputs are **partial**. The imported numerical data comprise the published beaked catch totals, five historical annual series and the complete short-term projection table. Age-specific observations and fitted states remain unavailable. The 2024 SCR 24/032 assessment report is an explicit source-access blocker, not evidence that the underlying data do not exist.

This review records source facts and gaps only; it contains no downstream model settings or comparison results.


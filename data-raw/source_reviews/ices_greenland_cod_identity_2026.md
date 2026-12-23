# Greenland cod identity and source curation

**Review date:** 2026-11-03

**Inventory:** ICES Stock Information Database snapshot retrieved 2026-10-28
**Scope:** Three distinct Greenland cod advice units; N-WISC source curation completed as a partial database import.

## Identity and assessment boundaries

ICES lists West Greenland offshore spawning cod (cod.21.1.osc), West Greenland inshore spawning cod (cod.21.1.isc), and East Greenland-Iceland offshore spawning cod (cod.21.27.1.14) as separate advice units. The West Greenland inshore advice unit contains two separately assessed components: northern inshore cod (cod.21.1a-c, N-WISC) and southern inshore cod (cod.21.1d-f, S-WISC). Keep the inshore advice unit as one stock record and retain component identity in the assessment scope and output region.

The Greenland cod units are distinct from the ICES cod stocks already represented in the canonical database, which cover the North Sea/West of Scotland and Northeast Arctic.

## Screening and curation status

- **West Greenland offshore (cod.21.1.osc): partially curated.** The 2026 report identifies the analytical SAM run NWWG26_WOSC_v1 for 2000-2025, with commercial catch-at-age, age-specific bottom-trawl indices, a gillnet CPUE index, age-specific weights and maturity, and fixed M=0.2. Table 13.3.1 provides recruitment at age 2, SSB, total catch, and Fbar ages 5-8 with 95% intervals. These numerical summaries provide checks on the fitted object below.
- **West Greenland inshore (cod.21.1.isc): partially curated.** The 2026 report retains the analytical SAM assessment for N-WISC (cod.21.1a-c); it says the updated S-WISC model (cod.21.1d-f) was not used for advice and the stock receives Category 5 catch-based advice. This import covers N-WISC only. It does not treat S-WISC as a separate stock or add model results that were not used for official advice.
- **East Greenland-Iceland offshore (cod.21.27.1.14): not eligible for the age-based comparison batch at present.** The 2026 report says the SAM model failed to fit observed catches for some ages (up to 92%) and was not a robust basis for advice. ICES used Category 5 catch-based advice; no comparable official population or F outputs were identified.

## West Greenland run and data checks

### Inshore

The inshore chapter reports fitted years 2000-2025 and names the SAM run NWWG25_N-WISC. Table 15.3.1 reports age-2 recruitment, SSB, total catch, and Fbar for ages 5-8. The historical recruitment, SSB, and Fbar rows include 95% confidence limits. Catch is blank for 2001 because the report says no commercial samples were available to split that year's catch by stock. The report states that M is fixed at 0.2 per year for all ages, maturity is fixed between years, and catch-at-age is calculated annually from commercial catches. It describes annual multimesh gillnet CPUE data for N-WISC in area 1B for 2002-2024, but the chapter does not provide the numeric age-specific input arrays, exact model age range, or fractional-year survey timing. No values were imputed for these missing inputs.

The public ICES SAG source-data page for assessment key 20951 is labelled assessment year 2025. Its latest reported values differ from Table 15.3.1 in the 2026 report (2025 recruitment 6795 and SSB 9242 on the SAG page, versus recruitment 7294 and SSB 10112 in the 2026 report). Key 20951 is therefore retained as a separate earlier published summary and was not mixed into the 2026 record.

The earlier run named in the chapter ends in 2024. Its results are excluded.

### Offshore

The offshore chapter describes commercial catch-at-age, yearly catch weights, stock weights from the Greenland bottom-trawl survey, maturity fixed between years, and M fixed at 0.2 for all ages. Age-specific relative abundance indices were estimated with an INLA spatial model using Greenland Groundfish Survey G2064 and German Groundfish Survey G4355; a combined WOSC gillnet CPUE index covers 2002-2025. The chapter cites Buch et al. 2026b (NWWG WD05) for the SAM inputs, but the numeric age arrays, model age range, and within-year timing are not printed in the chapter.

Table 13.3.1, pages 176-177, reports 2000-2025 recruitment at age 2, SSB, total catch, and Fbar ages 5-8 with 95% confidence intervals for recruitment, SSB, and Fbar. Catch is blank for 2001 because no commercial sampling was available; no value was imputed. The 2026 fitted series is retained separately from the public ICES SAG key 19562, which is labelled assessment year 2025. The SAG page gives 2025 recruitment of 8,601 thousand and SSB of 19,666 tonnes, whereas the 2026 report gives 7,554 thousand and 23,227 tonnes; the 2025 values were not mixed into the 2026 record.

The archived 2026 run supplies the missing observation and state arrays.

## Cached sources

The official [ICES 2026 NWWG report](https://doi.org/10.17895/ices.pub.32414577), chapters 13 and 15, is cached under source_cache/shared/ices_greenland_cod_2026/. The local sources.csv manifest records URLs, retrieval dates, file sizes, and SHA-256 values. The derived west_offshore_summary_2026.csv transcribes only Table 13.3.1, pages 176-177; assessment_summary_2026.csv transcribes only Table 15.3.1, pages 204-205. Both derived tables are recorded in the local manifest.

The public [ICES SAG summary for inshore key 20951](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=20951) and [offshore key 19562](https://sg.ices.dk/ViewSourceData.aspx?key=19562) are cited only to distinguish the 2025 assessments from the 2026 report. Neither is the source of the imported 2026 values.

The 2026 advice pages and other Greenland cod chapter PDFs remain cached as described in the source manifest.

## Native-object retrieval follow-up, 2026-11-03

With `stockassessment` installed, `fitfromweb()` was tried again for the named
`NWWG26_WOSC_v1` and `NWWG25_N-WISC` runs. Both failed while receiving the
`run/model.RData` response from the source host. The attempted URLs and failure
messages are cached in `sam_retrieval_2026_11_03.csv` alongside the existing
sources. The later retrieval supersedes these access limitations.

## Matched SAM runs, 2026-12-23

The [inshore fit](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/NWWG26_N-WISC_v1/run/model.RData) and [offshore fit](https://stockassessment.org/datadisk/stockassessment/userdirs/user3/NWWG26_WOSC_v1/run/model.RData) reproduce all 26 annual values and limits in Tables 15.3.1 and 13.3.1 for recruitment, January SSB and Fbar. Checks allow 0.501 in the published SSB and recruitment units and 0.0055 per year for Fbar to allow for rounding. Both fits pass the gradient and Hessian checks. Each run has its own checksum manifest.

Observations are the exponentiated SAM log inputs. Missing values, including the 2001 stock allocation, stay missing. The gillnet survey is at 0.55 of the year and the offshore trawl at 0.615. Both use ages 2 to 10+ for population states. Inshore fishing starts at 3. A single F state represents 9 and 10+. Both models fix M at 0.2. The model configuration records observation groups and recruitment changes. The N-WISC recruitment breakpoint follows the fitted 2010 split.

Stock and catch weight measurements remain separate from fitted weight surfaces. January N times fitted stock weights and supplied maturity reproduces SSB in every year. Fitted values have delta-method SEs and log-Wald intervals. Extra years of weight states, the unsampled commercial allocation and the underlying genetic and spatial input processing are outside this extraction.

The 102 missing catch and index cells agree with the two fitted objects.
In 2000 both runs include catches of 0.0001 thousand fish at ages 9 and 10+,
and the offshore run also includes one at age 2. These are the values supplied
to SAM. We could not establish how they were assigned before modelling.

For northern inshore cod, multiplying available catch numbers in thousands
by catch weights in kg gives 1,506.19 t in 2005 and 1,824.36 t in 2006.
Older ages are missing in those years. The reported totals of 1,508 and
1,826 t are retained separately.

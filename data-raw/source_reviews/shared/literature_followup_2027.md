# Follow-up to six published stock lists

On 1 January 2027 we checked the archived crosswalks against the
[candidate register](../../../database/candidates.csv) and working assessment
table. Eleven of the first 35 stocks added in 2027 have links to these
studies. Nine have matching register keys and two were identified by
species and area in the Adriatic. All eleven have partial coverage.
The agency reports supply the data. A link does not imply that today's
stock boundary or assessment matches the study series.

## Historical labels

- **[Pélissié et al. and RAM Legacy](ram_legacy_2026.md).** Of 315 labels,
  the 134 likely links have assessments and 30 overlaps need boundary checks.
  Ten of 73 candidate leads now point to records. Six are new in this batch,
  covering [four British Columbia herring units](dfo_pacific_herring_areas.md),
  [Iberian sardine](../ices_iberian_sardine_8c9a.md) and [Pacific bluefin](../noaa_pacific_bluefin_2024.md).
  The other four are Northeast Atlantic mackerel, western horse mackerel
  and two megrim units.
- **[Edgar et al.](edgar_2024.md).** The 102 original links remain. Six of
  47 candidate labels now point to runs. Five overlap the RAM follow-ups
  (four herring, including the Queen Charlotte Islands lead, and Northeast
  Atlantic mackerel). [Chatham Rise hake](../mpi_hake_chatham_rise_2020.md)
  covers HAK 4 and part of HAK 1. Retain 33 boundary checks, including
  historical North Sea sprat versus the wider 3.a and 4 unit. No new match
  was verified for the 29 unlinked names. Another 19 fall outside marine finfish.
- **[Marshall et al.](marshall_2025.md).** Of 85 series, 59 retain their
  original links. Four [regional tautog units](asmfc_tautog_2025.md) already
  had separate 2025 assessments. All 18 candidate-only series still lack
  linked runs. Keep the historical Gulf of Maine cod unit, two rock sole
  taxon checks and an unspecified black rockfish area separate.

## ICES codes

Three of the original 19 candidate-only codes in the [ICES crosswalk](ices_studies_2026.md)
now link to assessments. Drouineau et al. include all three. Winker and
Albertsen include Iberian sardine and [sprat](../ices_sprat_3a4.md).
[North Sea horse mackerel](../ices_north_sea_horse_mackerel.md) has 2025
age tables that cannot fill the missing 2026 tables. Keep the runs separate.

| Study list | Distinct codes | Assessment | Candidate only | Check unit |
| --- | ---: | ---: | ---: | ---: |
| Winker inventory | 82 | 67 | 9 | 6 |
| Albertsen inventory | 81 | 67 | 8 | 6 |
| Albertsen included | 79 | 66 | 7 | 6 |
| Drouineau included (67 series) | 65 | 54 | 11 | 0 |
| Winker or Drouineau included | 93 | 75 | 12 | 6 |
| All codes including supplementary exclusions | 102 | 80 | 16 | 6 |

## Previously unlinked stocks

Thirteen of the 78 unlinked RAM labels have documented follow-ups. Earlier
[source checks](ram_legacy_2026.md) cover two Pacific cod areas, two
redstripe rockfish units, Hecate Strait rock sole, Namibian hake, Gulf
menhaden, Chilean jack mackerel and three South Australian snapper labels.
Two Spencer Gulf labels lead to one larger unit. The new [Adriatic anchovy](../gfcm_anchovy_adriatic.md)
and [sardine](../gfcm_sardine_adriatic.md) records both cover GSAs 17 and 18.
The remaining 65 labels need verification before counting additional stocks.

- For [northern Spain anchovy](https://gfcmsitestorage.blob.core.windows.net/documents/SAC/SAFs/SmallPelagics/2019/ANE_GSA_6_2019_ESP.pdf)
  (`ANCHMEDGSA6`), clarify which model informed advice. The F/FMSY
  of 0.7 on PDF page 21 agrees with neither 0.64/0.54 (2+) nor 0.65/0.51
  (3+) on page 38. The GSA 6 sardine record covers a different species.
- Check [Chatham Rise smooth oreo](edgar_2024.md) for commercial and survey
  ages from the same run. Revisit U.S. candidates for partial coverage.
  For example, [Gulf of Alaska flathead sole](https://apps-afsc.fisheries.noaa.gov/Plan_Team/2022/GOAflathead.pdf)
  survey age samples were excluded from the likelihood.

Recheck the register links from the repository root with
`Rscript data-raw/scripts/shared/check_literature_followup_2027.R`.

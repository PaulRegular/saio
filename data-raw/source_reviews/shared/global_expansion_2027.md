# International assessment sources, January 2027

This review covers 36 distinct marine stocks with 41 assessment records.
Each record includes observed ages or age-specific biological inputs and
official estimates. All 41 have partial input and output coverage. The
[protocol](../../PROTOCOL.md) explains how these decisions differ from
complete recovery of the data used by an assessment.

## Scope and unit checks

- **Mediterranean Sea (9) and Black Sea (4).** The GFCM forms give numerical age tables for named runs, often older than the most recent advice. Keep the reporting year and terminal year separate. [Small pelagic screening](mediterranean_small_pelagics_2027.md) documents competing model choices. Southern and Northern Alboran sardine are separate units. Each Adriatic small pelagic spans two subareas.
- **Southwest Pacific (7).** The Chatham Rise hake record covers HAK 4 and part of HAK 1. The other records cover five Australian coastal assessments and Torres Strait Spanish mackerel. Count the Moreton and Fraser contributions to each combined Queensland assessment once.
- **Northwest Atlantic (6).** The two Florida coasts have separate assessments for snook and spotted seatrout. Southern flounder covers multiple states. Retain the southern red drum unit separately from northern red drum.
- **Northeast Pacific (5).** State assessment of Northern Southeast Inside sablefish uses its own observations. Check biological overlap with federal assessments in any combined analysis. The [four BC herring records](dfo_pacific_herring_areas.md) retain separate 2017 and 2025 runs. Do not combine older sample ages with current model estimates.
- **North Pacific (2).** This label covers stocks spanning regional boundaries. The [tuna commission review](tuna_commissions_2027.md) records joint assessments, run selection and unresolved age inputs.
- **Northeast Atlantic (3).** Keep the separate North Sea horse mackerel reports from 2025 and 2026. The other assessments are Iberian sardine and North Sea, Skagerrak and Kattegat sprat.

The [six-list follow-up](literature_followup_2027.md) distinguishes verified units from similar historical labels. The [southern Africa review](southern_africa_2027.md) identifies unresolved decisions about production runs. This was a targeted search. Public documentation in English and the availability of age data both influence geographic coverage.

## Numerical checks

The batch adds 440 assumptions, 31,400 input rows and 21,530 output rows.
Row counts include explicitly missing observations. The structural checks
and source tests cover the appended data. Five assessments triggered the
[standard value screen](../../scripts/004_screen_values.R).

| Assessment | Explanation and treatment |
|---|---|
| [Chatham Rise hake](../mpi_hake_chatham_rise_2020.md) | Only visible observed bars were digitized. Partial sums below one are expected. Leave missing bars blank. |
| [North Sea horse mackerel](../ices_north_sea_horse_mackerel.md) | The 2025 report has gaps including age 15+ in 2012. Preserve printed zeros separately. |
| [East coast spotted mackerel](../qld_spotted_mackerel_east_coast.md) | Incomplete digitized ages include a 2006 sum of 0.98. Retain the readings without renormalizing. |
| [Eastern Ionian hake](../gfcm_hake_eastern_ionian.md) and [red mullet](../gfcm_red_mullet_eastern_ionian.md) | Gaps in commercial age data include 2007. Never infer those observations from estimated states. |

The individual source reviews give figure scales, table discrepancies,
omissions and unresolved uncertainty. Recheck the relevant English report
and exact source files before replacing any partial series.

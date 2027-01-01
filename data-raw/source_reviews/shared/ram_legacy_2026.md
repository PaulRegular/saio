# From RAM Legacy to current assessments

Reviewed 31 December 2026. The [stock crosswalk](ram_legacy_2026.csv) records the initial
comparison of [Pélissié et al.](https://doi.org/10.1126/sciadv.aed7911), supplement Table S1,
with the [digitization release](https://github.com/PaulRegular/saio/releases/tag/saio-2026-12-23-digitization)
and the [975-entry register](https://github.com/PaulRegular/saio/blob/507d6ac36f5e4cdc6d281824f24380c6d4497295/database/candidates.csv).
The last column links the first four follow-ups to their candidate keys. The table below
records subsequent reviews. Check current status in [candidates.csv](../../../database/candidates.csv).

The study uses [v4.61](https://doi.org/10.5281/zenodo.7814638). The 315 identifiers from
the authors' [selection rules](https://doi.org/10.5281/zenodo.20059643) agree with Table S1.
Names, areas and jurisdictions suggested 134 likely represented units, 30 possible overlaps,
73 candidate leads and 78 without an obvious match. The links are provisional. Multiple
leads use a vertical bar. For 171 identifiers the RAM catch and biomass series name different
source assessments. We used the studies to find original assessments and took no observations
or estimates from the RAM series.

## English sources reviewed

- **Namibia and South Africa.** HAKESPPSAF refers to [Namibian hake](../natmirc_hake_namibia.md).
  The [South African resource review](https://www.dffe.gov.za/sites/default/files/reports/research/fisheries/statusofsouthafrican_marinefisheryresources2025.pdf)
  describes a separate species-disaggregated Cape hake assessment (CHAKESA, DEEPCHAKESA).
  Verify the advice model and species allocations before taking catches from older
  [reference cases](https://open.uct.ac.za/server/api/core/bitstreams/b9d7df16-61ba-41bd-805c-066db0c914be/content).
  Reconcile the two interacting sardine components (SARDSAS, SARDSAW) within the management
  procedure. ANCHOSA requires the acoustic series and age inputs for the same run.
  For CTRACSA seek the 2024 horse mackerel working paper SWG-DEM/12. For ECSOLESASC
  the Agulhas sole overview does not establish an age-specific abundance index.
- **Canada.** [North](../dfo_redstripe_bc_north.md) and [South](../dfo_redstripe_bc_south.md)
  redstripe are separate assessments. [English sole](https://waves-vagues.dfo-mpo.gc.ca/Library/338923.pdf)
  (ESOLEHS) uses a delay-difference assessment. Aggregate indices and mean weights cannot
  establish observed age distributions. The
  [Newfoundland plan](https://www.dfo-mpo.gc.ca/fisheries-peches/ifmp-gmp/groundfish-poisson-fond/2021/groundfish-poisson-fond-2_3klmno-eng.htm)
  lists 2+3K redfish and American plaice under moratorium. ACADRED2J3K needs a species
  and boundary check. AMPL23K is separate from the 3LNO assessment. No complete English
  run with matching age inputs was verified for either.
- **Australia.** The [2026 AFMA summaries](https://www.afma.gov.au/sites/default/files/2026-01/SESSF-Species-Summaries-2026.pdf)
  distinguish eastern and western pink ling (NZLINGESE and NZLINGWSE) and multiple orange
  roughy zones (OROUGHYSE). Check run-specific composition data and boundaries. Avoidance
  of eastern gemfish (GEMFISHSE) and low catches of redfish (REDFEAUS) complicate the
  interpretation of recent indices. Eastern redfish and Bight redfish are distinct.
  [Eastern](https://www.afma.gov.au/sites/default/files/2025-02/stock-assessment-for-eastern-jackass-morwong-2020-21.pdf)
  and [western](https://www.afma.gov.au/sites/default/files/2025-02/stock-assessment-for-western-jackass-morwong.pdf)
  jackass morwong (MORWONGESE, MORWONGWSE) and [tiger flathead](https://www.afma.gov.au/sites/default/files/2025-02/stock_assessment_for_tiger_flathead_tier_1_2022.pdf)
  need length frequencies and compatible conditional ages by fleet and year. Age at length
  alone cannot give the marginal age distribution. [South Australia's 2025 assessment](https://pir.sa.gov.au/sardi/snapper-recovery/snapper-science-program/monitoring_and_assessment/stock-assessment-report)
  treats Spencer Gulf and West Coast together. See the 2022 fallback below.
- **United States.** MENATGM identifies [Gulf menhaden](../gsmfc_gulf_menhaden.md).
  Atlantic menhaden is a different species.

## Wider inventory

Run `Rscript data-raw/scripts/shared/screen_ram_legacy.R` from the repository root with
the [cached files](../../provenance/shared/ram_legacy/sources.csv) and the digest package.
It checks the study IDs and writes a local inventory to `results/ram_legacy_v4.66.csv`.
[v4.66](https://doi.org/10.5281/zenodo.14043031) has 1,438 distinct identifiers including
1,218 chordates. Of the 315 historical identifiers 312 recur. The three SA snapper
codes above are absent. The 906 other chordate identifiers include previously assessed
stocks, synonyms and changed boundaries. Name hits ignore case and surrounding spaces.
The inventory shows which RAM series have assessment references. A blank survey
biomass field cannot rule out a survey in the assessment report.

South Africa's 2025 review gives replacement yields by coast
for monkfish. This does not establish catch or survey ages. Continue to require
English documentation of the detailed assessment before curation.

## Checks beyond the study list

Of the 906 other chordate IDs, 192 shared a scientific name with an assessed stock,
559 matched only a name in the register, and 155 had neither match at the initial screen.
These are starting points for checking stock boundaries. For instance, the combined
Namibian stock has two species in SAIO. Use the reviewed follow-up key for it.

## Further source checks

The next 18 assessments have partial input and output coverage. The linked reviews
identify the run, units, sources, and any values read from plots. The historical
identifiers guided the search. Stock boundaries and the use of an assessment for advice
come from the corresponding agency.

| Lead | SAIO stock reviews | Assessment and limits |
| --- | --- | --- |
| RSOLEHSTR | [5CD](../dfo_rock_sole_5cd.md) and [5AB](../dfo_rock_sole_5ab.md) | Only 5CD corresponds to Hecate Strait. The 2013 assessment also covers 5AB separately. Female catch, age samples and posterior estimates have distinct series for each area. |
| PCOD5ABCD and PCODWCVANI | [5ABCD](../dfo_pacific_cod_5abcd.md) and [3CD](../dfo_pacific_cod_3cd.md) | The 2023 update covers 3CD. Retain the 2020 assessment for 5ABCD. Both use aggregate observations. |
| BC walleye pollock | [North](../dfo_pollock_bc_north.md) and [South](../dfo_pollock_bc_south.md) | The 2017 assessments use delay-difference models. Survey indices and mean weights are available. |
| SNAPSAUSNSG, SNAPSAUSSSG and SNAPSAUSSGSV | [Spencer Gulf and West Coast](../sardi_snapper_sgwc.md) and [Gulf St Vincent](../sardi_snapper_gsv.md) | Two Spencer Gulf leads refer to parts of one larger unit. Keep the two published 2022 units separate. The full 2025 report could not be checked. |
| New Zealand giant stargazer | [STA 3](../mpi_stargazer_sta3.md), [STA 5](../mpi_stargazer_sta5.md) and [STA 7](../mpi_stargazer_sta7.md) | The 2026 Plenary reports indicators for the 2025, 2017 and 2026 assessments respectively. The historical STA 7 age model belongs to a different run. |
| KMFLOUNBSAI | [Kamchatka flounder](../afsc_kamchatka_flounder_bsai.md) | Reuse NOAA:10002 despite the different scientific name. The 2026 projection relies on the 2024 full assessment. Only the survey provides age distributions. |
| WEAKFISHATLC | [Atlantic weakfish](../asmfc_weakfish_atlantic.md) | ASMFC retained the 2019 assessment after declining to use the 2025 update for management. Catch and survey ages remain incomplete. |
| ATLCROAKMATLC | [Northern croaker](../asmfc_atlantic_croaker_north.md) and [southern croaker](../asmfc_atlantic_croaker_south.md) | The 2026 benchmark splits the fishery at Cape Lookout. Retain the two new units separately. Observations by age conditional on length could not be recovered in full. |
| MEGVII-VIIIabd | [Northern megrim](../ices_megrim_north_7b_k8abd.md) and [southern megrim](../ices_meg_27_8c9a.md) | The original lead covers the northern unit only. The November 2026 working group chapters give catch numbers by age for both areas. Neither supplies a verified individual weight schedule. |
| CHTRACCH | [Chilean jack mackerel](../sprfmo_chilean_jack_mackerel.md) | SC14 uses the same fishery data for a single stock and two regional components. Preserve one assessment with separate output scenarios. Far North has length frequencies only. |

The [northern](https://github.com/ices-advice/2026_hke.27.3a46-8abd/blob/main/2026_hke.27.3a46-8abd_assessment/data.R) and [southern](https://github.com/ices-advice/2026_hke.27.8c9a/blob/main/2026_hke.27.8c9a_assessment/data.R)
European hake analyses use length observations. The [2025 western and central Pacific skipjack files](https://github.com/PacificCommunity/ofp-sam-skj-2025-diagnostic/tree/f33de3a9d6f3acb02a0717340c1cc325f89f2eb6)
contain length frequencies, catch, catch rates and tagging data. Fitted age distributions in these
models do not provide observed ages. Retain the current screening decisions for these three units.

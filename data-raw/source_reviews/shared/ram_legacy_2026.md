# From RAM Legacy to current assessments

Reviewed 31 December 2026. The [stock crosswalk](ram_legacy_2026.csv) records the initial
comparison of [Pélissié et al.](https://doi.org/10.1126/sciadv.aed7911), supplement Table S1,
with the [digitization release](https://github.com/PaulRegular/saio/releases/tag/saio-2026-12-23-digitization)
and the [975-entry register](https://github.com/PaulRegular/saio/blob/507d6ac36f5e4cdc6d281824f24380c6d4497295/database/candidates.csv).
The last column links four follow-ups to current candidate unit keys. Check their current
status in [candidates.csv](../../../database/candidates.csv).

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
  redstripe are separate assessments. The [rock sole report](https://waves-vagues.dfo-mpo.gc.ca/Library/363948.pdf)
  describes weighted commercial and survey ages. RSOLEHSTR is a good lead for 5CD only.
  Verify the female-only series and sample weights separately from 5AB.
  [English sole](https://waves-vagues.dfo-mpo.gc.ca/Library/338923.pdf) (ESOLEHS) and
  [Pacific cod](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/4127698x.pdf)
  (PCOD5ABCD, PCODWCVANI) have delay-difference assessments. Aggregate indices and mean
  weights cannot establish observed age distributions. The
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
  treats Spencer Gulf and West Coast together. Reconcile SNAPSAUSNSG and SNAPSAUSSSG
  to that unit and SNAPSAUSSGSV to Gulf St Vincent before comparing historical areas.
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

For further checking, [New Zealand STA 7](https://www.mpi.govt.nz/dmsdocument/69993/direct)
has a historical model with survey and commercial ages for west coast South Island.
Check the accepted run and its area first. The two
[BC pollock units](https://waves-vagues.dfo-mpo.gc.ca/Library/40712205.pdf) use
delay-difference models. South Africa's 2025 review gives replacement yields by coast
for monkfish. This does not establish catch or survey ages. Continue to require
English documentation of the detailed assessment before curation.

## Checks beyond the study list

Of the 906 other chordate IDs, 192 shared a scientific name with an assessed stock,
559 matched only a name in the register, and 155 had neither match at this checkpoint.
These are starting points for checking stock boundaries. For instance, the combined
Namibian stock has two species in SAIO. Use the reviewed follow-up key for it. Bering
Sea and Aleutian Islands Kamchatka flounder (KMFLOUNBSAI) is already in the register
as NOAA:10002 under a different scientific name. The [NOAA report](https://apps-afsc.fisheries.noaa.gov/plan_team/2022/BSAIkamchatka.pdf)
includes sparse survey ages. The fishery age series remains unverified.

Two Atlantic States Marine Fisheries Commission leads warrant a closer look.

- [Weakfish, 2025](https://asmfc.org/wp-content/uploads/2025/08/WeakfishAssessmentUpdate_August2025.pdf)
  (WEAKFISHATLC) has two fleets and ages through 6+ in the update covering 1982–2023.
  Look for the numerical age inputs and check which surveys can be resolved by age.
- [Atlantic croaker, 2026](https://asmfc.org/wp-content/uploads/2026/12/AtlanticCroakerBenchmarkStockAssmt_PeerReviewReport_Nov2026_1.pdf)
  (ATLCROAKMATLC) needs a new crosswalk. The benchmark splits the fishery at Cape
  Lookout. Some surveys provide only length data. Check each current unit separately
  before assigning the historical observations.

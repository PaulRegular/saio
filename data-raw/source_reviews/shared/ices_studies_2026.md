# Northeast Atlantic stock inventories in three recent studies

This [crosswalk](ices_studies_2026.csv) uses the stock codes in the
[Albertsen et al. depensation study](https://doi.org/10.1111/faf.12872),
the [Winker et al. rebuilding study](https://doi.org/10.1111/faf.70066)
and the [Drouineau et al. recruitment study](https://doi.org/10.1016/j.pocean.2026.103886).
The [manifest](../../provenance/shared/ices_studies_2026/sources.csv)
identifies the exact files. The studies guide source selection. Assessment
values and stock boundaries need confirmation in official publications.

- The [rebuilding archive](https://github.com/Henning-Winker/ICES-Bmsy-FaF/tree/6ca6c0f25ce02ad74be5685cb3434c70b8302e34)
  has 82 named stocks in its initial assessment collection. The crosswalk
  uses this screening inventory. Some analyses use fewer stocks.
- The [recruitment supplement](https://ars.els-cdn.com/content/image/1-s2.0-S007966112600220X-mmc1.docx)
  lists 67 included series under 65 codes. Three cod series belong to
  cod.27.46a7d20. Its separate list of 25 excluded stocks is marked in
  the CSV. Only nine codes occur exclusively in the excluded list.
- The [stock selector](https://maxcardinale.shinyapps.io/Indicators/) cited by
  Albertsen et al. lists 81 codes. All occur in the Winker inventory, which
  also includes anf.27.3a46. Of the 81, 65 have an assessment in SAIO,
  ten have only a candidate record and six need an identity check.
  The paper excludes northern shrimp (pra.27.3a4a) and eastern Baltic cod
  (cod.27.24-32), leaving 79 for analysis. The two Albertsen columns
  distinguish the starting list from those 79. The authors report an
  unfished equilibrium biomass of zero under the depensatory fit for
  eastern Baltic cod. This exclusion concerns their analysis only.
- The Winker and Drouineau inventories have 54 codes in common. Of 93 distinct
  included codes, 72 match a SAIO assessment by stock code, 15 have
  candidate records only and six require boundary or naming review.
  Including the supplementary exclusions gives 102 codes, 77 assessment
  matches, 19 candidate-only codes and six requiring review. These counts
  include the two WGWIDE additions below. An exact historical stock code
  does not establish a match to a current assessment year.

## Six stock codes requiring review

| Study code | Candidate interpretation to verify before adding a unit |
|---|---|
| cod.27.1-2coastN | Likely punctuation variant of cod.27.1-2.coastN, northern Norwegian coastal cod. |
| cod.2127.1f14 | Check coverage against cod.21.27.1.14 in East Greenland and Iceland. |
| cod.21.1 | Check the West Greenland inshore and offshore split (cod.21.1.isc and cod.21.1.osc). |
| cod.27.47d20 | Historical North Sea unit. Compare with the current Northern Shelf cod boundary cod.27.46a7d20. |
| ple.27.21-23 | Compare with the wider Baltic plaice assessment ple.27.21-32. |
| hom.27.2a4a5b6a7a-ce-k8 | The current western horse mackerel code adds Division 3.a. Use the current unit. |

No historical unit is automatically merged. The historical cod.27.6a and
her.27.6a7bc codes have existing SAIO records. The newer cod grouping and
separate herring assessments require their own run identifiers.

## WGWIDE follow-up

The rebuilding inventory includes Northeast Atlantic mackerel. Drouineau et al.
list that stock among their exclusions but include the current western
horse mackerel stock. The 2026 chapters recovered numerical inputs and fitted age matrices for
[Northeast Atlantic mackerel](../ices_mac_27_nea.md) and
[western horse mackerel](../ices_western_horse_mackerel_ne_atlantic.md).
The available [North Sea horse mackerel chapter](https://ndownloader.figshare.com/files/69495975)
stops at Table 6.3.3 despite references to subsequent assessment tables.
[ICES SAG 25921](https://sag.ices.dk/SAG_API/StockXmlDownload/25921)
provides aggregate results. The missing age matrices require a separate
source search.

Run `Rscript data-raw/scripts/shared/screen_ices_studies_2026.R` from the
SAIO root with the cached sources. Add `--write` to refresh the crosswalk
against the local working tables. The comparison ignores capitalization
but keeps punctuation, areas and substock definitions distinct.

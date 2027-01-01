# Historical assessment series in Edgar et al. (2024)

The [stock list](edgar_2024.csv) covers all 230 labels in the
[archived analysis](https://doi.org/10.5281/zenodo.12043237) for
[Edgar et al.](https://doi.org/10.1126/science.adl6282). The study compares
successive assessments. Its historical labels help locate sources but do
not identify today's adopted runs. No estimate was imported from the study.

## Reading the screen

The comparison uses the pre-expansion SAIO tables and candidate register
of 31 December 2026 (before the tautog and mackerel updates). Read the
geographic label together with the reported taxon. The stock ID or
candidate unit points to the closest record to inspect.

- 102 labels have a likely assessment link and 47 have a candidate link only.
- 33 require a boundary check. For instance, the two Bothnian herring series
  share a more recent unit, while the California cabezon row points to two
  areas separated by `|`. Retain the published labels, even the inconsistent
  area on the western herring series and the ling taxon in New Zealand.
- 19 are outside the marine finfish screen.
- 29 have no clear link. This is an investigation list, not a count of
  eligible production assessments. Check for alternative names, changed
  boundaries and available English assessment documents first.

## Follow-up sources

The two Chatham Rise smooth oreo entries merit checking separately.
Fisheries New Zealand published an [OEO 4 stock assessment](https://www.mpi.govt.nz/dmsdocument/36381)
and [age samples](https://www.mpi.govt.nz/dmsdocument/31830) covering a 1991
trawl survey, 2008–09 commercial catch and 2016 acoustic survey. These
samples alone do not give annual removals at age. The
[OEO 3A plenary](https://fs.fish.govt.nz/Doc/26071/oreos-oeo-3a-black-oreo-and-smooth-oreo-fisheries-assessment-plenary-may-2025-volume-2.pdf.ashx)
covers both black and smooth oreo. Confirm species, current run and
observation coverage before deciding what to extract.

Use `Rscript data-raw/tests/test_edgar_2024.R` to check the crosswalk
and, when available, the [archived list](../../provenance/shared/edgar_2024/sources.csv).

For Australian jackass morwong, the [western assessment](https://www.afma.gov.au/sites/default/files/2025-02/stock-assessment-for-western-jackass-morwong.pdf)
and [eastern assessment](https://www.afma.gov.au/sites/default/files/2025-02/stock-assessment-for-eastern-jackass-morwong-2020-21.pdf)
document ages conditional on length. In particular, the western document
describes a preliminary base case. Verify the adopted models and paired
length distributions before interpreting any age samples as annual stock
or fleet compositions.

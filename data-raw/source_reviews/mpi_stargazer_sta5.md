# Giant stargazer, New Zealand STA 5

## mpi_stargazer_sta5_2017

[Fisheries New Zealand, May 2026 Plenary, volume 3](https://fs.fish.govt.nz/Doc/26243/Fisheries-Assessment-Plenary-May-2026-Volume-3.pdf.ashx)
identifies this assessment in section 5 of the stargazer chapter.
[Shared source](../provenance/shared/mpi_plenary_2026_v3/sources.csv) ·
[Importer](../scripts/shared/import_mpi_stargazer.R) ·
[Checks](../tests/test_mpi_stargazer_source.R)

The 2017 assessment ends in fishing year 2015–16. The Plenary describes the
standardisation in section 4.2. The update by Langley (2017) is listed as an
unpublished working paper. Figure 5 on p. 1786 supplies the primary black
series from positive targeted bottom-trawl catches. Exclude the red series
from the more recent reporting system. The figure is stored as raster tiles.
The importer records the point centres and 95% confidence bars at 236 dpi,
rounded to about 0.01 index units. The 2013 lower bound is ambiguous.

The second panel on p. 1791 independently shows the start near 1, the
1993 peak near 1.25, a low near 0.86 in 2001 and the final value near 0.94.
The reported 94% of target is a separate ratio. Raw vessel effort and the
unrounded model output were unavailable. Reported landings remain distinct
from the adjusted catch used in the standardisation.

Table 4 landings start with 1986–87 and use the ending year. The commercial
code covers the genus and the chapter estimates over 99% giant stargazer.
The four earlier MAF years have a different reporting basis. The index
used to assess status appears in both inputs and outputs and represents
one series. It measures relative abundance on its native scale. No
absolute spawning biomass, numbers at age or instantaneous F are implied.

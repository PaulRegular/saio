# US archived assessment inputs, January 2027

Run the original stock-specific imports first. From the SAIO root, the commands below require the cached files listed in the two shared manifests. Both check the file digests before reading the observations. Omit --write to preview. A complete second application verifies the existing records. A partial application stops for review.

~~~
Rscript data-raw/scripts/shared/us_bam_compositions.R --write
Rscript data-raw/scripts/shared/us_pacific_ageing.R --write
Rscript data-raw/tests/test_us_archived_inputs.R
~~~

## South Atlantic BAM

The [NOAA research paper](https://repository.library.noaa.gov/view/noaa/61271/noaa_61271_DS1.pdf#page=8) identifies the [author archive](https://github.com/nikolaifish/bamExtras/tree/c3e80505343e8f8bc1881d23afb68db54aed362c/data). The dat and rdat objects have separate digests in data-raw/provenance/shared/us_bam_extras_c3e8050/sources.csv. The earlier reviews describe the coverage of the printed reports. This supplement supersedes their statements about the availability of machine-readable compositions for the runs below.

For each run, all available reported N and instantaneous F cells by year and age and all annual spawning totals agree with the archived results within half a unit of the printed precision. The archived N values are in fish. The printed N tables use thousands. SEDAR 73 measures spawning output in units of 100 million eggs. The file labelled GagGrouper identifies Cobia and was rejected. Other unmatched revisions were not used.

Every imported matrix comes from the observation side (.ob) and agrees with its own dat block, years, supplied sample-size row and fish-count row. sample_size holds the supplied .n and notes give .nfish. No fitted effective sizes, predicted proportions or residuals were used. Survey compositions retain their original proportions. All seven runs supply identity matrices for age misclassification. Columns give true age, rows give read age. Keep raw fish counts, working-paper proportions and fitted inputs distinct. Using them as independent replicates would double-count fish. Pooled samples retain missing years and a unique observation ID.

| Run | Added age cells | Added length cells | Added age error cells | Added recruitment years | Source limits |
|---|---:|---:|---:|---:|---|
| noaa_atlantic_cobia_sedar58_2020 | 312 | 48 | 256 | 0 | The 1986-2017 commercial length pool has no single observation year. The 1999 label is for plotting. |
| noaa_greater_amberjack_south_atlantic_sedar59_2020 | 240 | 25 | 100 | 0 | Recreational discard lengths pool 2013-17. Commercial ages differ from SEDAR59-WP05. Keep the two sources distinct. |
| noaa_red_grouper_south_atlantic_sedar53_2017 | 832 | 4130 | 256 | 40 | The 2012 SERFS age vector sums to 0.975 in both files. No rescaling. WP05 commercial allocations differ from fitted inputs. |
| noaa_south_atlantic_red_porgy_sedar60_2020 | 994 | 61 | 196 | 46 | The commercial trawl lengths pool 1977, 1979, 1984 and 1986-88. The plotted 1977 label is not an annual observation. |
| noaa_snowy_grouper_south_atlantic_sedar36u_2021 | 938 | 1710 | 625 | 0 | Fitted age proportions end at 14+ whereas the population extends to 25+. No forecast recruitment added. |
| noaa_south_atlantic_spanish_mackerel_2022 | 0 | 0 | 121 | 35 | Existing 825 age proportions match exactly. Commercial handline and cast-net samples are pooled. No 2021 recruitment added. |
| noaa_south_atlantic_red_snapper_sedar73_2021 | 701 | 783 | 400 | 0 | SEDAR 73 data and 1950-2019 histories verify the run despite a stale SEDAR 41 title in the rdat. Two commercial discard length pools. Excludes 2024 update. |

The new fitted recruitment series use t.series$recruits exactly and agree with the youngest column of N.age. The series are age 1 in 1976-2015 for red grouper, age 1 in 1972-2017 for red porgy and age 0 in 1986-2020 for Spanish mackerel. The following projection years and inferred uncertainty are excluded.

## Pacific Stock Synthesis

Each original model package is linked in data-raw/provenance/shared/us_pacific_ageing/sources.csv. The checksums cover the actual data members in the existing stock caches. The script compares year, definition and supplied sample size against the stored observation IDs, including excluded observations. Only keys referenced by positive-year, positive-fleet composition rows are retained. Alternate key definitions, sentinel defaults and unused keys are excluded. Model age begins at zero. These means and SDs describe age reading by true age.

| Assessment | Source rows checked | Positive rows | Keys | Ages | Entries |
|---|---:|---:|---|---|---:|
| noaa_west_coast_widow_2025 | 616 | 600 | 1/2 | 0-40 | 164 |
| noaa_petrale_sole_pacific_coast_2023 | 809 | 737 | 2/3/4/5/7 | 0-40 | 410 |
| noaa_yellowtail_rockfish_north_2025 | 855 | 599 | 1 | 0-40 | 82 |
| noaa_quillback_california_2025 | 253 | 128 | 1 | 0-80 | 162 |
| noaa_cowcod_southern_california_2019 | 438 | 425 | 1/2 | 0-60 | 244 |
| noaa_uswc_rougheye_blackspotted_2025 | 1988 | 1929 | 1/2/3/4/5/6/7 | 0-140 | 1974 |
| noaa_vermilion_rockfish_or_wa_2021_oregon | 661 | 661 | 1/2 | 0-65 | 264 |
| noaa_vermilion_rockfish_or_wa_2021_washington | 324 | 324 | 1 | 0-68 | 138 |
| noaa_pacific_coast_longnose_skate_2019 | 95 | 91 | 1/2 | 0-30 | 124 |

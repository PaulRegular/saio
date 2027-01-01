# United States recruitment synthesis

Marshall RC, Collie JS, Bell RJ, Spencer PD and Minto C (2025). [Temporal patterns and regional comparisons of recruitment rates of United States fish stocks](https://doi.org/10.1111/faf.12862), *Fish and Fisheries* 26, 1–15. Published online in 2024. The authors used published assessments and information from assessment scientists.

The [crosswalk](marshall_2025.csv) follows Table 1a–e in the [NOAA manuscript](https://repository.library.noaa.gov/view/noaa/67174/noaa_67174_DS1.pdf), PDF pages 21–23. Dates identify the study series. The regions are those used by the authors. The linked SAIO units are leads for checking coverage, and historical series may differ in spatial extent or model from later assessments. No study estimates enter the database.

## Screening on 2026-12-31

The 85 series cover 84 stocks. Both Pacific halibut series refer to the same stock. Of the 85 series, 59 correspond to assessments in SAIO before screening, one to the historical Gulf of Maine cod unit, and 18 to candidates already reviewed. Striped bass links directly to the stock record. Three other series require care.

- The California Current black rockfish row does not resolve the state area. Check NOAA 14407, 14408 and 14409 before assigning a unit.
- Both Gulf of Alaska rock sole rows give *Lepidopsetta bilineata*. The regional names suggest NOAA 10836 and 10040 but do not establish a species match. Both candidates already have source reviews in the register.

The four remaining rows cover tautog in Massachusetts–Rhode Island, Long Island Sound, New Jersey–New York Bight and Delaware–Maryland–Virginia. [ASMFC's 2025 assessment](https://asmfc.org/wp-content/uploads/2025/11/2025TautogStockAssessmentUpdate_Oct2025.pdf) confirms four separate regional models and status determinations. The earlier model years in the study do not supersede this update.

Run `Rscript data-raw/scripts/shared/check_marshall_2025.R` from a full clone with the [cached manuscript](../../provenance/shared/marshall_2025/sources.csv) and SAIO commit `9cf2bea` to reproduce the historical register matches and check the table dates. The ordered candidate keys reflect manual stock and area review.

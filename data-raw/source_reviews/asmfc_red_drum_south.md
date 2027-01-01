# Red drum, US southern Atlantic stock

## `asmfc_red_drum_south_2024`

The [2024 ASMFC benchmark](https://asmfc.org/wp-content/uploads/2025/01/RedDrumBenchmarkStockAssmt_PeerReviewReport_2024.pdf) and [official review outcome](https://asmfc.org/news/press-releases/red-drum-benchmark-stock-assessment-finds-mixed-results-for-the-northern-and-southern-stocks-2/) distinguish the southern Stock Synthesis assessment from the northern traffic light analysis. South Carolina, Georgia and Atlantic Florida form one southern unit. Fishing years begin September 1. The series runs from 1981 to the preliminary 2022 anchor. The status determination uses 2021.

Table 26 reports recreational landings and releases in thousands of fish by state. Releases are counts before the 8% mortality adjustment. Of the ten series in Table 31, Table 58 uses seven. The importer keeps the means relative to each series mean and log-scale errors. Dates are fractions of the September–August year using equal months. October 15, July 1 and July 15 correspond to 1.5, 10 and 10.5 months after September 1.

Table 67 gives the final maturity and weight coefficients. The latter differ from Table 51. The model fixes age-2 M at 0.233 and calculates other ages from growth. Table 72 reports beginning-of-year numbers in thousands, grouping ages 20–41 at 20+. Its printed age cells sum to the annual total within rounding. Tables 73–74 include 95% bounds for female SSB, relative status, age-2 F and spawning potential ratio. SSB was 8,276 tonnes in 2021 and 7,878 tonnes in 2022.

Age and length compositions, exact internal weight and mortality schedules and full input files remain unresolved. No independent survey age series was reconstructed from model numbers.

The [source manifest](../provenance/asmfc_red_drum_south_2024/sources.csv) identifies the English report used for this partial import. Restore it to `source_cache/asmfc_red_drum_south/asmfc_red_drum_south_2024/` and run `source("data-raw/scripts/asmfc_red_drum_south/import_2024.R")` from the repository root for a read-only extraction. The importer checks the file size and SHA-256 before reading the tables.

# Run from SAIO root. The SAIO classifications refer to the pre-screening
# snapshot at 9cf2bea, even if a candidate has since been imported.
path <- "source_cache/shared/marshall_2025/us-stock.pdf"
manifest <- read.csv("data-raw/provenance/shared/marshall_2025/sources.csv")
pdf <- readBin(path, "raw", file.size(path))
stopifnot(digest::digest(pdf, serialize = FALSE, algo = "sha256") == manifest$sha256)
lines <- unlist(strsplit(pdftools::pdf_text(pdf)[21:23], "\n"))
dates <- regmatches(lines, regexpr("[0-9]{4}-[0-9]{4}[[:space:]]+[0-9]{4}", lines))
dates <- do.call(rbind, strsplit(dates, "[-[:space:]]+"))
stopifnot(nrow(dates) == 85L)

# Stock SMART numbers in Table 1 order. Four new units use ASMFC region
# codes. The Pacific halibut pair is a single stock with alternative series.
keys <- scan(text = "
10455 10019 10508 10572 11562 10520 10519 10515 10518 10029 10030 10035 10034
10164 11089 10311 10388 10187 10385 10286 STRIPED 10191 DMV LIS MARI NJ_NYB WEAKFISHATLC
10005 10547 AMB 14516 14821 14822 10413 15050 12193 15051 10415 17357 10562 10022 10566 10462 12194 12195 10460 10523 10545 10011 15342 15340 10466 10190 10461 10564 10568 10426 10393
10004 11443 10559 10016 10417 10506 11082 11082 11056 10058 10836 10040 10513
10026 10003 11662 11382 10015 10054 10002 10416 12745 12746 11055 10956 10511 10510
", what = "", quiet = TRUE)
names <- strsplit(c(
  "Acadian redfish|American plaice|Atlantic cod GOM|Atlantic herring|Atlantic wolffish|Haddock GB|Haddock GOM|Pollock|White hake|Winter flounder GB|Winter flounder SNE|Yellowtail flounder CC/GOM|Yellowtail flounder SNE",
  "Atlantic mackerel|Atlantic menhaden|Black sea bass|Bluefish|Butterfish|Golden tilefish|Scup|Striped bass|Summer flounder|Tautog DMV|Tautog LIS|Tautog MARI|Tautog NJ-NYB|Weakfish",
  "Arrowtooth flounder|Aurora rockfish|Black rockfish|Blackspotted/rougheye|Blue/deacon CA|Blue/deacon OR|Bocaccio|Cabezon N CA|Cabezon OR|Cabezon S CA|Canary rockfish|Chilipepper|Darkblotched rockfish|Dover sole|Greenstriped rockfish|Kelp greenling|Lingcod north|Lingcod south|Longspine thornyhead|Pacific hake|Pacific ocean perch|Petrale sole|Quillback rockfish CA|Quillback rockfish OR|Sablefish|Sanddab|Scorpionfish|Splitnose rockfish|Widow rockfish|Yelloweye rockfish|Yellowtail rockfish north",
  "Arrowtooth flounder|Blackspotted/rougheye|Dusky rockfish|Flathead sole|Northern rockfish|Pacific cod|Pacific halibut AAF short|Pacific halibut coast-wide short|Pacific ocean perch|Rex sole|Rock sole north|Rock sole south|Walleye pollock",
  "Alaska plaice|Arrowtooth flounder|Atka mackerel|Blackspotted/rougheye|Flathead sole|Greenland turbot|Kamchatka flounder|Northern rockfish|Pacific cod AI|Pacific cod BS|Pacific ocean perch|Sablefish|Walleye pollock AI|Walleye pollock BS"
), "|", fixed = TRUE)
stopifnot(length(keys) == nrow(dates), sum(lengths(names)) == length(keys))

# The crosswalk records leads, not an assertion that a historical series
# and the current assessment unit have identical definitions.
snapshot <- function(table) {
  rows <- system2("git", c("show", paste0("9cf2bea:database/", table, ".csv")), stdout = TRUE)
  read.csv(text = rows, colClasses = "character", na.strings = "", check.names = FALSE)
}
candidates <- snapshot("candidates")
candidate <- paste0("NOAA:", keys)
candidate[keys == "WEAKFISHATLC"] <- "ASMFC:WEAKFISHATLC"
candidate[keys %in% c("AMB", "STRIPED")] <- NA
new <- keys %in% c("MARI", "LIS", "NJ_NYB", "DMV")
candidate[new] <- paste0("ASMFC:TAUTOG_", keys[new])
stopifnot(all(candidate[!new & !is.na(candidate)] %in% candidates$candidate_id))
stock <- candidates$matched_stock_id[match(candidate, candidates$candidate_id)]
stock[keys == "STRIPED"] <- "ck_nefsc_garmiii_saxatilis_gom_chatt"
status <- ifelse(is.na(stock), "candidate_only", "represented")
status[keys == "10508"] <- "historical_unit"
status[keys == "AMB"] <- "unresolved_area"
status[keys %in% c("10040", "10836")] <- "verify_rock_sole"
status[new] <- "new_regional_unit"
result <- data.frame(
  table = rep(paste0("1", letters[1:5]), lengths(names)),
  region = rep(c("NE", "MDA", "CC", "GOA", "BSAI"), lengths(names)),
  stock = unlist(names), start_year = dates[, 1], end_year = dates[, 2],
  assessment_year = dates[, 3], candidate_id = candidate,
  prior_stock_id = stock, screening = status
)
out <- "data-raw/source_reviews/shared/marshall_2025.csv"
if ("--write" %in% commandArgs(TRUE)) {
  write.csv(result, out, na = "", row.names = FALSE)
} else {
  stopifnot(identical(result, read.csv(out, colClasses = "character", na.strings = "")))
}
print(table(status))

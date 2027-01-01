# Run from the SAIO root. Add --write once after registering the candidate.
source("data-raw/scripts/shared/asmfc_atlantic_croaker_2026.R", local = TRUE)
croaker <- import_croaker("south")

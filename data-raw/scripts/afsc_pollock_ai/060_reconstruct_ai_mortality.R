# Model 15.1, SAFE pp. 13-14 and 17. Return the recoverable year-age
# block as a replacement for the earlier 2024-only reconstruction.
ai_reconstruct_mortality <- function(outputs, root = ".") {
  id <- "afsc_pollock_ai_2024"
  pdf <- file.path(root,"source_cache/afsc_pollock_ai", id,"AIpollock_SAFE_2024.pdf")
  raw <- readBin(pdf,"raw",n = file.size(pdf))
  stopifnot(digest::digest(raw, serialize = FALSE, algo = "sha256") ==
              "782eba375552da875f80e0821ef5e5cf50782007f7e206ac5e326c111477ebf3")
  pages <- pdftools::pdf_text(pdf)
  stopifnot(grepl("mean value over all", pages[13], fixed = TRUE),
            grepl("2008-2024",pages[14],fixed = TRUE),
            grepl("estimated terminal (2008-2024) fishery selectivity",pages[17],fixed = TRUE),
            grepl("Average fishing mortality rates over all ages",pages[49],fixed = TRUE))
  # The heading says full selection. Footnote a and the model definition
  # identify the arithmetic age mean instead. The adjacent ratio is excluded.
  f_table <- grep("^ *(200[89]|201[0-9]|202[0-4])[*]? +0[.]",
                  strsplit(pages[49],"\n")[[1]],value = TRUE)
  annual <- read.table(text = gsub("*", "", f_table, fixed = TRUE))
  f <- subset(outputs, assessment_id == id & measure == "Fbar" & year >= 2008)
  f <- f[order(f$year),]
  stopifnot(nrow(annual) == 17L, identical(annual$V1, 2008:2024),
            nrow(f) == 17L, all(f$year == annual$V1), all(f$value == annual$V2),
            all(f$age_group == "1-15+"), all(f$unit == "per year"))
  fishery <- grep("^ *Fishery +0[.]", strsplit(pages[47],"\n")[[1]],value = TRUE)
  sel <- scan(text = sub("^ *Fishery +","",fishery),quiet = TRUE)
  stopifnot(identical(sel, c(.020,.039,.081,.176,.331,.511,.740,rep(1,8))))
  # The projection table scales the plateau to 1. AMAK fits mean-one
  # selectivity, so the scale cancels in this ratio.
  F <- outer(annual$V2, sel / mean(sel))
  stopifnot(max(abs(rowMeans(F) - annual$V2)) < 1e-12)
  data.frame(assessment_id = id, type = "mortality", measure = "fishing_mortality_at_age_reconstructed",
             fleet = "Combined fishery", survey = NA_character_, sex = "combined",
             region = "Aleutian NRA", season = NA_character_, year = rep(2008:2024,each = 15),
             age = rep(1:15,17), age_group = rep(c(rep(NA_character_,14),"15+"),17),
             value = as.vector(t(F)), se = NA_real_, lwr = NA_real_, upr = NA_real_,
             unit = "per year", source_type = "derived_source_output",
             source_reference = paste("https://files.npfmc.org/SAFE/2024/AIpollock.pdf",
                                      "pp. 13-14, 17. Tables 1A.20 and 1A.23, footnote a."),
             notes = paste("AMAK Model 15.1, combined sexes. Annual arithmetic mean F times fishery selectivity",
                           "divided by its mean over ages 1-15+. Table 1A.20 applies throughout the 2008-2024",
                           "selectivity block. Both components rounded to 0.001. No uncertainty reconstructed."),
             scenario = NA_character_)

}

# Kamchatka flounder in the Bering Sea and Aleutian Islands

## Identity and run

NOAA Stock SMART 10002 lists *Reinhardtius evermanni*. The [2024 BSAI SAFE chapter](https://files.npfmc.org/SAFE/2024/BSAIkamchatka.pdf) by Bryan, Siddon and Ianelli uses *Atheresthes evermanni*. The stock, species and region identify the same unit (RAM KMFLOUNBSAI), distinct from arrowtooth flounder.

The [December 2024 SSC report](https://meetings.npfmc.org/CommentReview/DownloadFile?fileName=SSC+Report+Dec+2024_FINAL.pdf&p=2587e1ac-2a37-4a80-b68b-7a8c7e7a02ca.pdf), pp. 31-32, supports the 2024 update of ADMB Model 16.0b. The [October 2026 SSC report](https://meetings.npfmc.org/CommentReview/DownloadFile?p=72476d9c-c900-4f64-8e25-bb9dc7842c26.pdf&fileName=SSC%20Report%20October%202026%20FINAL.pdf), p. 28, identifies the 2026 update as a harvest projection from that assessment. The last full run is 2024. Retain the designation 16.0b from pp. 2 and 7 and Tables 7-6 to 7-8 despite abbreviated headings in Tables 7-5 and 7-9.

[Shared file provenance](../provenance/noaa_flatfish_screening_20261029/sources.csv) covers the SAFE chapter and both SSC reports. Use the [importer](../scripts/afsc_kamchatka_flounder_bsai/import_afsc_kamchatka_flounder_bsai_2024.R) from the repository root. No native input file was located.

## Fishery and survey observations

- Table 7-1 gives annual Kamchatka catch in tonnes for 1991-2024. Use the Kam column. Apportionment was 10% through 2007. The 2008-10 entries imply 34%, 42% and 54%, agreeing with p. 5 despite the caption's 31%, 45% and 55%. Species-specific catch follows from 2011. Use 4,955 t for preliminary 2024 catch, expanded by 1.03 (pp. 1-2 and Table 7-1). Page 13 gives 5,773 t, the value used in the 2025-26 projections.
- Table 7-2 reports fish measured for length by sex, 2008-11 and 2018-24. Use the annual cells. They add to 65,221 fish (23,828 males and 41,393 females), whereas the printed totals are 66,438 (24,402 and 42,036). Page 6 includes 2024 lengths, while pp. 1 and 5 indicate 2023 as the last year. These counts describe samples. The multinomial weight is 25. No observed catch numbers or compositions by age were verified, so the stock remains ineligible for the age-input screen.
- Table 7-3 and p. 5 give 53 survey biomass estimates in tonnes with CVs. The EBS shelf, EBS slope and Aleutian Islands surveys represent different areas with separate catchability. The index equation gives no explicit sampling fraction. Retain only listed assessment years. Dashes for absent surveys provide no observations. The length histograms and native age-length transition matrices remain outstanding.
- Use the age-composition inventory confirmed twice on pp. 5-6. The slope contributes 2002 and 2012 and the Aleutian Islands contribute 2010, 2016, 2018 and 2022. Page 9 names only 2010 for Aleutian ages. The additional 2014 Aleutian and 2016 slope panels on p. 52 correspond to length years and are omitted. The input sample size of 200 on p. 9 is a likelihood weight.

## Reading survey ages from Figure 7-10

Page 52 displays female red and male blue bars as proportions of the combined survey-year sample. The importer renders at 460 dpi, locates age centers from horizontal tick marks and reads the colored heights around the zero line. The vertical scales are 4,010 pixels per unit in panel a and 7,640 in panel b. Checks include center shifts of one pixel, prominent bars in all six panels, and joint sums within 0.007 of one. Values are approximate to about 0.001. A zero means no resolved bar.

Retain plotted ages from 2 through the last labelled tick (60 or 40). Tiny marks below the model's first age, including a mark left of age zero in 2002, are excluded. No renormalization or automatic pooling into age 25+ was applied. These digitized distributions describe the samples before model age grouping. They are neither direct survey abundance by age nor fishery age samples.

## Biology and model results

Table 7-4 gives female maturity directly. Page 7 fixes M at 0.11 per year for both sexes. For ages 2-25, combine the reported sex-specific von Bertalanffy length in cm with the allometric weight equation in grams. This reconstructs weight at mean length at integer ages. Native model rounding, interpolation and within-year offsets are unresolved.

Use the right-hand 2024 columns of Tables 7-5, 7-6 and 7-8, including 2023-24 where the old columns are blank. Keep the reported standard deviations of parameters and the printed confidence bounds for female SSB and age-2 recruitment. The female Aleutian survey midpoint appears fixed at 23 following a bound issue (p. 11, in the selectivity discussion, despite use of the term maturity). Table 7-5 lacks a clear current midpoint. Only its current female slope of 0.08 is transcribed. Table 7-4 remains the maturity source.

The current recruitment column omits units. Its values in thousands of fish agree in every year with summed Table 7-7 age-2 numbers in millions, within the rounding of two sex-specific cells. Table 7-7 reports 24 ages, 2 through 25+, rounded to whole millions. Table 7-8 gives full-selection F. No age-specific F surface is inferred. The historical series ends in 2024. Table 7-9 projections cover 2025-36 under seven distinct scenarios of the 2024 assessment.

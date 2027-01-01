# Walleye pollock in British Columbia, BC North

## dfo_pollock_bc_north_2017

[DFO advice 2018/020](https://waves-vagues.dfo-mpo.gc.ca/Library/40712205.pdf)
identifies two independent outer-coast assessments. BC North covers
PMFC 5C, 5D and 5E.
The [English research document 2021/004 by Starr and Haigh](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/40987395.pdf)
details the November 2017 review. The species is *Theragra chalcogramma*
in that report, also known as *Gadus chalcogrammus*. RAM WPOLLBCWN
identifies this unit. The assessment data come from DFO.

### Production model

The official advice pools 1,000 posterior draws from each of
three runs (F.2.3). S00 and S03 use all series with fixed M of 0.30
and 0.35 per year respectively. S10 uses 0.30 and drops both Goose
Island Gully and commercial CPUE. The gully lies outside BC North
but provides early observations for the other two runs (section 4).
All three use knife-edge recruitment at age 3. The abstract's count of
eight runs conflicts with the three northern and six southern runs named
in Appendix F. The draw counts in Tables 3 and 5 confirm the latter.

Each run uses a delay-difference model with knife-edge selectivity and
maturity at recruitment. Growth comes from the eastern Gulf of Alaska.
The local maturity ogives and age samples inform the discussion, while the
fit uses aggregate observations. There are no catch or index observations
by age in the fitted series.

### Observations and uncertainties

- Table A.7, North column, supplies 1967–2016 commercial trawl catches
  in tonnes including releases. The coastwide column includes unknown
  areas. The 2016 model input matches 2015. DFO identified
  incomplete 2016 catch reporting (A.3). Table E.1 lists 1980–2015, which conflicts with
  A.7 and the 1967 equilibrium start described in Appendix F.
- Tables B.4, B.6, B.9 and B.18 give Goose Island Gully, Hecate Strait
  assemblage, Hecate Strait synoptic and west coast Haida Gwaii
  synoptic biomass. The direct estimates in tonnes (Eq. B.4)
  are relative indices. The bootstrap CV is stored separately, with
  analytic CV and biomass bounds in the notes. Section 7 specifies
  original survey CVs without identifying which estimator was used.
  The text includes a 1995 gully survey but Table B.4 and Figure B.10
  end in 1994. Figure B.11 is the fraction of positive tows. The observed
  circles in the GB Reed panels of F.1 and F.24 supply the missing 1995
  biomass. Both give about 540 t. The other eight circles match Table B.4
  within 15 t in each panel, including the 1976 peak. The two traces
  of the same survey agree to within 10 t in 1995, about one pixel at
  360 dpi. Allow 10–20 t for reading error, small relative to survey
  uncertainty. The 1995 CV and exact model timing remain unknown.
- Table C.15 gives combined delta-lognormal bottom trawl CPUE with
  bootstrap 95% bounds. Table D.12 gives area-adjusted mean weights
  from unsorted trawl samples. The geometric mean matches the reported
  1.05594 kg per fish. Model CVs are 0.30 for CPUE and 0.15 for weight.
  Catch observation SD is unresolved.

### Outputs and remaining gaps

Tables 3 and F.6 agree on composite posterior medians and 5th–95th
percentiles. Beginning-2017 spawning biomass includes all mature,
exploitable fish of both sexes. The 2016 harvest rate is catch divided by
midyear vulnerable biomass. The lower reference is the minimum from which
biomass recovered to its 1967–2016 average. The upper reference is twice
that minimum in each posterior draw. The average biomass and harvest rate
have posterior medians of 7,837 t and 0.15. Individual model trajectories
and projections are separate from the composite summaries.

DFO and CSAS listings, federal publications and public model repositories
were checked on 2026-12-31. No newer detailed English assessment or native
production files were found. The federal publications PDF path returned an
archive notice. Both DFO PDFs are in `source_cache/shared/dfo_pollock_bc/`
with a [shared manifest](../provenance/shared/dfo_pollock_bc/sources.csv).

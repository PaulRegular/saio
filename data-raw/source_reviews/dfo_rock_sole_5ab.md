# Rock sole in Queen Charlotte Sound (5AB)

## dfo_rock_sole_5ab_2013

[DFO advice 2014/039](https://waves-vagues.dfo-mpo.gc.ca/Library/364200.pdf)
treats Queen Charlotte Sound and Hecate Strait as independent stocks.
Both are mostly southern rock sole, with northern rock sole possible in
catches. DFO therefore identifies the assessed fish as *Lepidopsetta* spp.
The November 2013 review underlies [Holt et al., Research Document
2016/009](https://waves-vagues.dfo-mpo.gc.ca/Library/363948.pdf). This is the
latest detailed English assessment located through CSAS, DFO publications
and regional listings. Searches of public data and Awatea repositories
did not locate the production files. Both documents are in
`source_cache/shared/dfo_rock_sole_bc/` with a [shared manifest](../provenance/shared/dfo_rock_sole_bc/sources.csv).

### Female-only base case

- Awatea starts at unfished equilibrium in 1945, ages 1 to 12+.
  Table A.8 supplies the **2013 assessment female catch** column. This is one
  midyear removal including discards and small survey catches. Discards before
  1996 and commercial catch for 2013 were estimated. Appendix E.4.2 describes
  carrying the 2012 catch forward. The table gives 329 t for both years.
  Some early female values exceed the total column because the female series
  includes reconstructed discards. The 2008–12 mean rounds to 316 t as in F.2.
- The long-term lognormal CPUE series starts in 1966 per Tables B.7 and E.4.
  The 1954 start on p. 8 conflicts with both and Fig. F.2. The split-CPUE
  sensitivity is excluded. Table C.9 gives QCS synoptic biomass for seven
  surveys through 2013. Keep survey biomass as published, without assuming
  a female fraction. The model scales vulnerable female biomass with q.
  The bootstrap CVs precede Francis adjustments. The choice of analytic
  or bootstrap CV and the final composition weights remain unresolved.
- The model uses fixed M of 0.2 per year, estimated selectivities and
  Beverton-Holt recruitment with log SD 0.6. Table D.3 combines observed
  female maturity at 1–5 with fitted values from age 6. Tables D.1–2
  give fixed growth and weight parameters. Length is in cm per Eq. D.1
  and the plotted axes, despite a reference to mm below Eq. D.2.
  The exact input weight vector and timing within age class were unavailable.

### Figure checks and gaps

Figures F.3–4 show ten commercial and six survey age samples after screening.
Only resolved black dots contribute to the 142 weighted age proportions.
The red lines are predictions. Visible proportions sum to 0.990–1.003.
One vertical pixel represents about 0.0019 and 0.0014 respectively.
Unresolved marks near zero remain missing.

Historical SSB, recruitment and exploitation use the black vector boxplots
in Figs. F.21, F.18 and F.19. The first year is 1945 by the decade ticks.
No red forecast boxes were used. SSB fell to about 1,150 t in 1998 and
rose to 2,560 t in 2013. The 2000 recruitment peak is about 6.13 million.
The first plotted recruitment median differs from equilibrium R0 in F.1.
It remains a plotted annual value. Readings are rounded to 10 t, ten thousand
fish or 0.00001 of vulnerable biomass. The published 1945 and 2014 spawning
biomasses and 2013 harvest rate take precedence. These have central 90%
credible intervals, compared with the historical plots' 95%. Posterior
tables F.1–2 also report q and reference points. The draws, annual N and
removals by age remain unavailable. Appendix E.6.3 and Appendix F disagree
on chain length but both report 1,000 retained draws. All three coverage
statuses remain partial.

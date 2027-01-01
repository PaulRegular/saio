# Rock sole in Hecate Strait (5CD)

## dfo_rock_sole_5cd_2013

[DFO advice 2014/039](https://waves-vagues.dfo-mpo.gc.ca/Library/364200.pdf)
confirms that this RAM RSOLEHSTR lead is a separate stock from [Queen
Charlotte Sound](dfo_rock_sole_5ab.md). DFO retains *Lepidopsetta* spp.
because a small northern rock sole contribution cannot be excluded.
The November 2013 assessment is documented in English in [Holt et al.,
Research Document 2016/009](https://waves-vagues.dfo-mpo.gc.ca/Library/363948.pdf).
No later detailed assessment or production files were located through CSAS,
DFO regional publications, open data and public Awatea repository searches.
Both documents are in `source_cache/shared/dfo_rock_sole_bc/` with a
[shared manifest](../provenance/shared/dfo_rock_sole_bc/sources.csv).

### Female-only base case

- Awatea starts at unfished equilibrium in 1945, ages 1 to 12+.
  One midyear removal includes reconstructed pre-1996 discards and survey
  catches. Table A.8 gives 477 t in 2012 and 480 t in 2013 in the female
  column. Retain the latter estimate including 2013 survey removals, even
  though E.4.2 refers to carrying the 2012 catch forward. The 2009–13
  mean is 577 t as in F.12. The total column omits early reconstructed
  discards and can be smaller than the female column.
- The pre-1996 CPUE observations in Fig. F.23 follow the long-term
  lognormal column in B.13 truncated after 1995. The later points follow
  the combined column in B.10, with a separate q. The 2005 peak of 1.851
  distinguishes the combined series from the positive-catch model.
  Tables C.3 and C.6 give eleven assemblage and five synoptic biomass indices.
  Use the original biomass without imposing a female fraction. Survey q
  scales selected female biomass. Bootstrap CVs precede Francis reweighting.
  The choice of analytic or bootstrap CV and final sample sizes remain unclear.
- M is estimated with a normal prior, mean 0.2 and SD 0.04. The fixed-M
  alternative is a sensitivity run. F.11 reports median M 0.2514 per year.
  Recruitment follows Beverton-Holt with log SD 0.6. The fixed female
  maturity in D.3 combines observed and fitted values. D.1–2 give growth
  and weight parameters. Length is in cm per Eq. D.1 and the plotted axes,
  despite a reference to mm below Eq. D.2. The exact weight vector and
  within-class timing remain unresolved.

### Figure checks and gaps

Figures F.24–26 identify the fitted years directly. Appendix D and
assumption E.2.10 disagree about the trip threshold. Use the panels
themselves, with 23 commercial years, five assemblage years and four
synoptic years. Only the black dots are observed proportions. The 298
resolved readings exclude boundary marks and red predictions. A pixel
represents about 0.0031, 0.0010 and 0.0006 respectively. The numerical
screen flags commercial panels in 1995–98. Their sums of 0.984, 0.976,
0.982 and 0.985 reflect omitted indistinct dots and limited resolution.
All panel sums range from 0.976 to 1.010. No proportions were rescaled.

Figures F.46, F.43 and F.44 provide historical SSB, recruitment and
exploitation from the black vector boxplots. The decade ticks place the
first box in 1945. Exclude red projection boxes. SSB reached its minimum in
2001 and was about 14,520 t by 2013. Recruitment peaks near 34 million
age-1 females in 1989. The initial plotted recruitment differs from
equilibrium R0 and remains a separate annual value. The readings are
rounded to 10 t, ten thousand fish or 0.00001 of vulnerable biomass.
The plots have central 95% credible intervals. F.11–12 report 90%
intervals for parameters and reference points, including the tabulated
1945 and 2014 SSB and 2013 exploitation. The posterior draws and annual
numbers and removals by age are unavailable. All three coverage statuses
remain partial.

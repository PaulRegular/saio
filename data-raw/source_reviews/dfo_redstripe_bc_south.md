# Redstripe Rockfish, BC South

## 2018 base case

DFO assessed PMFC 3CD5ABC (BCS) separately in 2018. The PMFC boundaries differ from fishery management boundaries. [Science Advisory Report 2018/049](https://waves-vagues.dfo-mpo.gc.ca/library-bibliotheque/40738644.pdf) and [Research Document 2021/014](https://waves-vagues.dfo-mpo.gc.ca/Library/40987449.pdf) describe the same assessment. The research document identifies *Sebastes proriger*. Use its spelling despite the advisory report title. No later detailed English replacement or public native Awatea bundle was identified. The [shared manifest](../provenance/shared/dfo_redstripe_bc_2018/sources.csv) records both PDFs.

The assessment uses Run 16, a Bayesian two-sex catch-at-age model. It starts in unfished equilibrium in 1940. Removals end in 2017 and mature female biomass extends to the start of 2018. Age class 1 represents the first year of life. Age 40 accumulates older fish. Recruitment follows Beverton–Holt with an equal sex split and log SD 0.6. The model estimates one M per sex, shared over years and ages. It uses half-Gaussian selectivity with a shift for males.

## Observations

Table A.4 gives landed and released tonnes combined across fisheries. The South column averages 732.4 t over 2013–17, consistent with the rounded average in Table F.19. Table C.13 supplies the combined bottom-trawl delta-lognormal CPUE series for 1996–2017. The geometric mean is one. Section C.6 identifies the combined bootstrap SE as the initial CV.

Use the survey order in Table E.1 and sections E.4.3 and F.3.1. Table 3 reverses the WCVI and QCS synoptic labels. The data come from Tables B.4 (Goose Island Gully), B.19 (WCVI), B.16 (Queen Charlotte Sound) and B.8 (triennial, Canada Vancouver only). Section B.4 explains that Table B.10 water-haul revisions were excluded from the run. The triennial series has fixed selectivity and no age samples. Survey tonnes come from Eq. B.4, separate from the bootstrap mean. Both bootstrap and analytic CVs are preserved. Which CV entered Awatea is unresolved. Indices and ages are observed at midyear. Index CVs have one process adjustment in quadrature. The final Francis age-composition weights were unavailable.

Table D.10 has a conflicting POP caption. Section 6.3, the adjacent redstripe text and Figure D.22 identify the final column as the shared female maturity vector. Above age 25 the text supplies full maturity. Tables D.6 and D.8 and section D.2.1 give survey growth and allometric coefficients by sex. Preserve those coefficients. The exact age-weight vector and timing within age classes are unavailable.

## Figure readings and checks

Figures F.64, F.65, F.69, F.73 and F.77 show 24 fishery and 14 survey panels, each split by sex. The [R reader](../scripts/shared/dfo_redstripe_figures.R) uses original image pixels. Observed dots darken the background, grid or coloured prediction line. It requires six visible pixel rows in the centre of a dot and omits indistinct baseline marks. A pixel spans about 0.0001–0.0006 in proportion. Allow roughly two pixels for locating a centre. Preserve 1,672 visible values rounded to four decimal places. Every panel remains partial. Joint-sex sums range from 0.9743 to 1.0014. No zeros were inferred and no values were rescaled. Mean ages calculated from retained marks agree with independent readings of Figure F.81 within 0.15 years at the tested anchors.

Tables F.18 and F.19 supply posterior medians and 5th and 95th percentiles. Beginning-year SSB is 26,149 t initially and 16,235 t in 2018. For 1941–2017 the solid black Run 16 line in Figure F.103 gives medians only, rounded to 10 t. One vertical pixel represents about 23 t, with greater uncertainty on steep segments. The minimum in 2004 agrees with the reported depletion low. Figure F.99 gives recruitment at printed years 1940–2017 in thousands of fish, rounded to the nearest 100 thousand. One pixel is about 76 thousand. Whiskers give the central 90% posterior interval, separate from reading precision. The first plotted recruitment differs from the virgin recruitment parameter. Neither replaces the other. The peak year 2001 agrees with the base-case trajectory, although the Appendix F narrative also refers to a 2000 recruitment event. Annual N and instantaneous F at age remain unavailable. The 2017 harvest rate is a proportion of vulnerable biomass.

Run the [source test](../tests/test_dfo_redstripe_bc_2018.R) from the repository root.

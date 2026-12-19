# Checking assessment data

Run these checks from the repository root with the local working tables.
Keep the source files that correspond to the recorded assessment run.

1. Run `Rscript data-raw/scripts/002_validate_database.R` for table structure,
   links, representation and required metadata.
2. Run `Rscript data-raw/scripts/004_screen_values.R nefsc_summer_flounder_2018`
   with one or more assessment IDs. Omit the IDs to screen all assessments.
   This step needs **data.table**. Output gives the count and first example
   per check and table. A blank result means no exceptions in the checks that
   applied. Sparse series and ambiguous groupings can escape these checks.
3. Compare the data with the actual source. The [review register](validation.csv)
   identifies the test under [tests/](tests/) for each reviewed assessment.
   For example, run `Rscript data-raw/tests/test_audit_summer_flounder.R`.
   These checks may need the local source cache and additional R packages.

## What to investigate

Investigate conflicting weight units, non-finite numbers, negative standard
errors and reversed bounds. Flags beginning with `review_` need interpretation.
Examples include a gap in an age series, a repeated composition, proportions
more than 0.01 from a sum of one, an estimate outside published limits or a
difference above 2% between matching ages and an annual aggregate.
A complete population series identical to catch at age is flagged when it
has at least ten cells and five distinct values. The composition check allows
both a shared and a separate denominator by sex, including samples with IDs
differing only in `_female` and `_male`. The thresholds
help find discrepancies. They do not establish whether a value is correct.
Check rounding, missing cells, age ranges, sexes, seasons, units, aggregation
and differences between means and medians before proposing a correction.

## What counts as evidence

Identify the stock, year, model version and run. Check catch and survey inputs,
biology, mortality, timing, major model assumptions, outputs and uncertainty
where available. Prefer complete comparisons of labelled age-by-year matrices
with native files. For reports, check cells across multiple years and ages,
including the boundaries, against original tables. Use independent totals or
cohort calculations only when the definitions agree. Avoid using the same
reshaping code for extraction and verification. A repeated value or a printed
inconsistency may belong to the original source. Preserve it and explain it.

Record one row per assessment in `validation.csv`. Use `checked` for the evidence
examined and `corrected` when a confirmed issue was fixed. Describe the scope
and remaining limitations. An entry does not certify every cell, imply complete
coverage or replace the extraction statuses in the assessment table. An absent
ID has no recorded source audit here. Revisit the entry after a source or
importer change. Fix confirmed errors in the importer and working data together,
add a test that detects the previous error and check the resulting changes by
assessment against the preceding snapshot.

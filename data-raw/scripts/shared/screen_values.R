# Numerical screening complements the structural validator. Checks prefixed
# review_ are leads for comparison with the source, not proof of an error.
source("data-raw/scripts/shared/audit_values.R", local = TRUE)

screen_values <- function(inputs, outputs) {
  ids <- unique(c(as.character(inputs$assessment_id), as.character(outputs$assessment_id)))
  stopifnot(length(ids) <= 1L)
  result <- data.frame(assessment_id = character(), check = character(),
    detail = character(), n = integer())
  if (!length(ids)) return(result)

  # Count exceptions, showing one example per check and table. Work on copies
  # so callers can reuse data.tables with native blanks and original ordering.
  add <- function(check, rows, what, extra = "") {
    if (!nrow(rows)) return()
    keys <- intersect(c("type", "measure", "fleet", "survey", "sex", "region",
      "season", "year", "age"), names(rows))
    example <- unlist(as.list(rows[1L, ..keys]), use.names = FALSE)
    example <- paste(example[!is.na(example) & nzchar(example)], collapse = " ")
    detail <- trimws(paste(what, example, extra))
    result <<- rbind(result, data.frame(assessment_id = ids, check, detail, n = nrow(rows)))
  }
  prepare <- function(x) {
    x <- data.table::as.data.table(x)
    if (!nrow(x)) return(x)
    for (col in setdiff(c("age", "year", "value", "se", "lwr", "upr"), names(x))) {
      data.table::set(x, j = col, value = NA_real_)
    }
    for (col in c("type", "measure", "fleet", "survey", "sex", "unit", "age_group")) {
      label <- if (col %in% names(x)) as.character(x[[col]]) else ""
      label[is.na(label)] <- ""
      data.table::set(x, j = col, value = label)
    }
    x
  }
  i <- prepare(inputs)
  o <- prepare(outputs)
  if (nrow(i)) {
    bad <- audit_weight_basis(i)
    if ("basis" %in% names(i)) {
      u <- tolower(trimws(i$unit))
      bad <- union(bad, which((u %in% c("g", "g_per_fish") & i$basis == "kg_per_fish") |
        (u %in% c("kg", "kg_per_fish") & i$basis == "g_per_fish")))
    }
    add("weight_basis", i[bad], "inputs", paste(i$unit[bad[1]], i$basis[bad[1]]))
    add("nonfinite", i[is.infinite(value) | is.nan(value)], "inputs")
  }
  if (nrow(o)) {
    invalid <- function(x) is.infinite(x) | is.nan(x)
    add("nonfinite", o[invalid(value) | invalid(se) | invalid(lwr) | invalid(upr)], "outputs")
    add("negative_se", o[se < 0], "outputs")
    add("reversed_interval", o[lwr > upr], "outputs")
    add("review_outside_interval", o[lwr <= upr & (value < lwr | value > upr)], "outputs")
  }

  # Compare an internal year with its two complete neighbouring years. Skip
  # sparse series, repeated keys, and early or terminal changes to the age range.
  strata <- c("fleet", "survey", "sex", "region", "season", "scenario", "unit", "year_basis", "partition")
  grid <- function(x, name) {
    if (!nrow(x)) return()
    if (name == "outputs") x <- x[type %in% c("population", "mortality", "biology")]
    if ("source_type" %in% names(x)) x <- x[!source_type %in% "derived_source_output"]
    z <- x[is.finite(year) & is.finite(age) & measure %in% c("numbers_at_age",
      "weight_at_age", "catch_weight_at_age", "maturity_at_age",
      "natural_mortality_at_age", "fishing_mortality_at_age") & type != "index"]
    if (!nrow(z)) return()
    keys <- intersect(c("type", "measure", strata), names(z))
    sizes <- z[, list(lo = min(age), hi = max(age), count = sum(is.finite(value)),
      unique_age = !anyDuplicated(age)), by = c(keys, "year")]
    data.table::setorderv(sizes, c(keys, "year"))
    sizes[, suspect := {
      complete <- unique_age & count >= 4 & count == hi - lo + 1
      flanked <- function(x) data.table::shift(x) & data.table::shift(x, type = "lead")
      flanked(complete) & year == data.table::shift(year) + 1 &
        year == data.table::shift(year, type = "lead") - 1 &
        unique_age & lo == data.table::shift(lo) & lo == data.table::shift(lo, type = "lead") &
        hi == data.table::shift(hi) & hi == data.table::shift(hi, type = "lead") &
        count < data.table::shift(count)
    }, by = keys]
    bad <- sizes[suspect == TRUE]
    add("review_age_grid", bad, paste(name, "year grids"), paste(bad$count[1],
      "values at ages", paste0(bad$lo[1], "-", bad$hi[1])))
  }
  grid(i, "inputs")
  grid(o, "outputs")

  # Use only a complete, unambiguous age distribution and an annual total
  # or explicitly aged recruit in the same population, unit and year.
  if (nrow(o)) {
    keys <- intersect(c(strata, "year"), names(o))
    pop <- o[type == "population" & measure == "numbers_at_age" & is.finite(year) & nzchar(unit)]
    if (nrow(pop)) {
      # Compare full catch and population series only if both have a single
      # value per year and age. This catches repeated tables in reports.
      if (nrow(i)) {
        catch <- i[type == "catch" & measure == "numbers_at_age" & is.finite(value)]
        keys_age <- c("year", "age", "unit")
        if (nrow(pop) >= 10 && nrow(pop) == nrow(catch) &&
            !anyDuplicated(pop, by = keys_age) && !anyDuplicated(catch, by = keys_age) &&
            all(is.finite(pop$value)) && data.table::uniqueN(pop$value) >= 5) {
          same <- merge(pop[, c(keys_age, "value"), with = FALSE],
                        catch[, c(keys_age, "value"), with = FALSE], by = keys_age)
          if (nrow(same) == nrow(pop) && all(same$value.x == same$value.y)) {
            add("review_population_matches_catch", pop, "outputs equal catch at every age and year")
          }
        }
      }
      ref <- pop[, if (.N >= 2 && all(is.finite(age)) && all(is.finite(value)) &&
          !anyDuplicated(age) && .N == max(age) - min(age) + 1 &&
          all(age_group == "" | (age == max(age) & age_group == paste0(age, "+")))) {
        list(total = sum(value), first = min(age), recruits = value[which.min(age)])
      }, by = keys]
      if (nrow(ref)) {
        z <- o[(type == "population" & measure == "total_numbers" & age_group == "" & is.na(age)) |
          (type == "recruitment" & measure == "recruitment" & is.finite(age))]
        z <- z[, if (.N == 1 && is.finite(value)) list(age = age, value = value),
          by = c(keys, "measure")]
        if (nrow(z)) {
          z <- merge(z, ref, by = keys)
          differs <- function(x, y) abs(x - y) > 0.02 * pmax(abs(x), abs(y), 1e-8)
          detail <- function(x, y) paste("reported", signif(x[1], 6), "from ages", signif(y[1], 6))
          totals <- z[measure == "total_numbers" & differs(value, total)]
          recruits <- z[age == first & differs(value, recruits)]
          add("review_age_total", totals, "outputs", detail(totals$value, totals$total))
          add("review_recruitment", recruits, "outputs", detail(recruits$value, recruits$recruits))
        }
      }
    }
  }

  if (nrow(i)) {
    z <- i[measure %in% c("proportion_at_age", "proportion_at_length", "conditional_proportion_at_age") &
      unit == "proportion" & is.finite(year)]
    if ("sample_size" %in% names(z)) z <- z[is.na(sample_size) | sample_size > 0]
    if (nrow(z)) {
      keys <- intersect(c("type", "measure", "year", setdiff(strata, "sex"), "basis",
        "observation_id", "length_bin_lower", "length_bin_upper", "age_error"), names(z))
      # Some paired sample IDs differ only in the sex suffix.
      if ("observation_id" %in% names(z)) {
        z[sex %in% c("female", "male") & endsWith(observation_id, paste0("_", sex)),
          observation_id := sub("_(female|male)$", "", observation_id)]
      }
      z[, bin := as.character(age)]
      if ("length_bin" %in% names(z)) z[measure == "proportion_at_length", bin := as.character(length_bin)]
      data.table::setorderv(z, c(keys, "sex", "bin"))
      # Some surveys normalize across both sexes, others within sex.
      vectors <- z[, if (.N >= 3 && all(is.finite(value)) && all(!is.na(bin) & nzchar(bin)) &&
          !anyDuplicated(paste(sex, bin))) {
        threshold <- 0.01 + 1e-12
        ok <- abs(sum(value) - 1) <= threshold || all(abs(rowsum(value, sex) - 1) <= threshold)
        signature <- if (ok && .N >= 5 && length(unique(value[value > 0])) >= 4) {
          paste(sex, bin, sprintf("%.17g", value), collapse = "|")
        } else NA_character_
        list(total = sum(value), closed = ok, signature = signature)
      }, by = keys]
      if (nrow(vectors)) {
        bad <- vectors[closed == FALSE]
        add("review_composition_sum", bad, "input vectors", paste("sum", signif(bad$total[1], 6)))
        v <- vectors[!is.na(signature)]
        if (nrow(v)) {
          v[, first_year := year[1L], by = c("measure", "signature")]
          repeats <- v[duplicated(v, by = c("measure", "signature"))]
          add("review_repeated_composition", repeats, "input vectors",
            paste("also in", repeats$first_year[1]))
        }
      }
    }
  }
  result
}

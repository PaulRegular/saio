# Compare one source matrix with one fully specified series. Labels, not
# positions in the long table, determine which source value belongs to a cell.
audit_age_matrix <- function(rows, reference, tolerance = 0) {
  stopifnot(is.matrix(reference), is.numeric(reference),
            !is.null(rownames(reference)), !is.null(colnames(reference)),
            !anyDuplicated(rownames(reference)), !anyDuplicated(colnames(reference)),
            length(tolerance) == 1L, is.finite(tolerance), tolerance >= 0)
  yr <- match(rows$year, rownames(reference))
  age <- match(rows$age, sub("\\+$", "", colnames(reference)))
  if (anyNA(yr) || anyNA(age) || anyDuplicated(data.frame(yr, age)) ||
      nrow(rows) != length(reference)) {
    stop("Expected exactly one record for each source year and age.")
  }
  expected <- reference[cbind(yr, age)]
  different <- xor(is.na(expected), is.na(rows$value)) |
    (!is.na(expected) & !is.na(rows$value) & abs(rows$value - expected) > tolerance)
  data.frame(year = rows$year, age = rows$age, stored = rows$value,
             source = expected)[different, , drop = FALSE]
}

# A unit mismatch can mislead readers even if every reported value is correct.
audit_weight_basis <- function(inputs) {
  u <- tolower(trimws(inputs$unit))
  grams <- u %in% c("g/fish", "g per fish", "grams per fish")
  kilograms <- u %in% c("kg/fish", "kg per fish", "kilograms per fish")
  which((grams & inputs$basis %in% "kg_per_fish") |
        (kilograms & inputs$basis %in% "g_per_fish"))
}

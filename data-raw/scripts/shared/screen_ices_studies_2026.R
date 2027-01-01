# Compare stock identifiers from three ICES studies with the current SAIO register.
screen_ices_studies <- function(database = "database", cache = "source_cache/shared/ices_studies_2026") {
  manifest <- read.csv("data-raw/provenance/shared/ices_studies_2026/sources.csv")
  files <- file.path(cache, manifest$file)
  for (i in seq_along(files)) {
    bytes <- readBin(files[i], "raw", file.size(files[i]))
    stopifnot(length(bytes) == manifest$bytes[i],
              digest::digest(bytes, serialize = FALSE, algo = "sha256") == manifest$sha256[i])
  }
  # Inspect names only. No FLCore methods or numerical assessment results are needed.
  env <- new.env(parent = emptyenv())
  stopifnot(identical(load(files[1], envir = env), "stksR"))
  w <- attr(env$stksR, "names")
  con <- unz(files[2], "word/document.xml", open = "rb")
  doc <- tryCatch(xml2::read_xml(con), finally = close(con))
  tables <- xml2::xml_find_all(doc, "//w:tbl")
  column <- function(i, j) {
    rows <- xml2::xml_find_all(tables[[i]], "./w:tr")[-1]
    vapply(rows, function(r) {
      cell <- xml2::xml_find_all(r, "./w:tc")[[j]]
      trimws(paste0(xml2::xml_text(xml2::xml_find_all(cell, ".//w:t")), collapse = ""))
    }, character(1))
  }
  d <- column(1, 2)
  excluded <- column(2, 1)
  subunits <- column(4, 2)
  stopifnot(length(w) == 82, !anyDuplicated(w), length(d) == 67, length(unique(d)) == 65,
            sum(grepl("^cod.27.46a7d20_", subunits)) == 3, length(excluded) == 25)
  # Albertsen et al. report two exclusions from the 81 stocks in the linked app.
  app <- xml2::read_html(files[3], options = c("RECOVER", "NONET"))
  a <- tolower(xml2::xml_attr(xml2::xml_find_all(app, "//select[@id='STOCKS']/option"), "value"))
  omitted <- c("pra.27.3a4a", "cod.27.24-32")
  stopifnot(length(a) == 81, !anyDuplicated(a), all(omitted %in% a),
            setequal(a, setdiff(tolower(w), "anf.27.3a46")))
  ids <- unique(c(w, d, excluded))
  key <- tolower(ids)
  ids <- ids[!duplicated(key)]
  key <- tolower(ids)
  stopifnot(length(ids) == 102, length(intersect(tolower(w), tolower(d))) == 54)
  get_table <- function(name) read.csv(file.path(database, paste0(name, ".csv")),
                                      colClasses = "character", na.strings = "", check.names = FALSE)
  register <- subset(get_table("candidates"), organization == "ICES")
  stocks <- get_table("stocks")
  assessments <- get_table("assessments")
  stock_codes <- tolower(stocks$authority_stock_id)
  candidate_codes <- tolower(register$official_stock_id)
  stopifnot(!anyDuplicated(candidate_codes[candidate_codes %in% key]),
            !anyDuplicated(stock_codes[stock_codes %in% key]))
  j <- match(key, candidate_codes)
  direct <- stocks$stock_id[match(key, stock_codes)]
  linked <- register$matched_stock_id[j]
  stock <- ifelse(is.na(direct), linked, direct)
  status <- ifelse(!is.na(direct), "stock_code",
                   ifelse(!is.na(linked), "register_link",
                          ifelse(!is.na(j), "candidate_only", "review_unit")))
  stopifnot(all(na.omit(stock) %in% stocks$stock_id))
  result <- data.frame(
    stock_code = ids, winker_inventory = key %in% tolower(w),
    albertsen_inventory = key %in% a, albertsen_included = key %in% setdiff(a, omitted),
    drouineau_included_series = tabulate(match(tolower(d), key), length(key)),
    drouineau_excluded = key %in% tolower(excluded), match_basis = status,
    candidate_id = register$candidate_id[j], stock_id = stock,
    has_assessment = stock %in% assessments$stock_id
  )
  result[order(key, method = "radix"), ]
}
if (sys.nframe() == 0L) {
  matches <- screen_ices_studies()
  print(with(matches, table(match_basis, has_assessment)))
  if ("--write" %in% commandArgs(trailingOnly = TRUE)) {
    write.csv(matches, "data-raw/source_reviews/shared/ices_studies_2026.csv", row.names = FALSE, na = "")
  }
}

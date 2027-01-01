source("data-raw/scripts/shared/gfcm_forms.R")

# Decompress the report's embedded RGB image at its original resolution.
extract_plot <- function(pdf, index, width, height) {
  b <- readBin(pdf, "raw", file.size(pdf))
  pos <- grepRaw(charToRaw("/Subtype/Image"), b, all = TRUE, fixed = TRUE)[index]
  stream <- grepRaw(charToRaw("stream"), b, offset = pos, fixed = TRUE)[1]
  header <- rawToChar(b[pos:(stream - 1L)])
  stopifnot(grepl(paste0("/Width ",width,"/Height ",height),header,fixed=TRUE),
            grepl("/DeviceRGB",header,fixed=TRUE),grepl("FlateDecode",header,fixed=TRUE))
  n <- as.integer(sub(".*?/Length ([0-9]+).*","\\1",header))
  p <- stream + 6L
  if (b[p] == as.raw(13)) p <- p+1L
  stopifnot(b[p] == as.raw(10))
  raw <- memDecompress(b[p+seq_len(n)], type="gzip")
  stopifnot(length(raw)==3L*width*height)
  aperm(array(as.integer(raw), c(3,width,height)),c(3,2,1))
}

# Each coloured age marker has one contiguous cluster of pixels at its year.
sardine_weights <- function(img) {
  colour <- pmax(img[,,1],img[,,2],img[,,3]) - pmin(img[,,1],img[,,2],img[,,3])
  t(vapply(107.5 + (0:19)*38.94, function(x) {
    col <- round(x)
    y <- which(colour[,col] > 80)
    marks <- split(y,cumsum(c(TRUE, diff(y) > 4)))
    stopifnot(length(marks) == 5)
    mid <- rev(vapply(marks,function(rows) weighted.mean(rows,colour[rows,col]),numeric(1)))
    round((599.5 - mid)*0.04/510, 4)
  }, numeric(5)))
}

# The darker line within each red ribbon gives the displayed estimate.
sardine_series <- function(img, rows, zero, scale, precision) {
  vapply(pmin(546,round(87.6 + (0:19)*24.19)),function(x) {
    r <- img[rows,x,1]
    g <- img[rows,x,2]
    points <- which(r - g > 12 & r < 234)
    stopifnot(length(points) > 0, diff(range(points)) < 6)
    centre <- weighted.mean(rows[points], 240 - r[points])
    round((zero - centre) * scale, precision)
  }, numeric(1))
}

adriatic_sardine <- function() {
  z <- gfcm_form("gfcm_sardine_adriatic", "PIL_GSA_17-18", "Mediterranean Sea",
                 2019, "assessment", "a4a", NA_character_)
  years <- 2000:2019
  rows <- function(p, years, width = 6L) {
    line <- grep("^20[0-9]{2} ", z$lines(p), value = TRUE)
    line <- line[lengths(strsplit(line," ")) == width]
    mat <- as.matrix(read.table(text = chartr(",", ".", line)))
    stopifnot(identical(mat[,1], as.numeric(years)) || identical(mat[,1], years))
    mat[,-1,drop = FALSE]
  }
  catch <- rows(25,years)
  bio <- as.matrix(read.table(text = grep("^[0-4] [01][.][0-9]+ [01]$",z$lines(6),value = TRUE)))
  stopifnot(all(bio[,1] == 0:4), any(grepl("catch.n .*units = thousands",z$lines(24))))
  survey <- function(p, years, label, name, season, fitted) {
    x <- z$matrix_input(rows(p,years), years, 0:4, "index", label, name, season = season)
    x$notes <- ifelse(x$age %in% fitted, "Retained in final a4a.", "Excluded age in final a4a.")
    x
  }
  weights <- sardine_weights(extract_plot(z$path,38,1024,683))
  cw <- z$matrix_input(weights, years, 0:4, "catch_weight", "Figure 6.1.3.5, PDF p. 27, weight at age",
                       transformation = "Marker centres from original raster on the linear kg scale.",
                       notes = "Approximate, one pixel about 0.00008 kg. Age 4+.")
  cw$source_type <- "digitized"
  sw <- cw
  sw$type <- "weight"
  sw$fleet <- ""
  sw$notes <- paste("Stock weights equal catch weights per section 6.1.3.", cw$notes)
  inputs <- rbind(
    z$matrix_input(catch, years, 0:4, "catch", "Table 6.1.3.1 and FLStock summary",
                   notes = "Joint raised catch at age as published. Age 4+."),
    cw, sw,
    z$input("M","natural_mortality_at_age","per_year",NA,0:4,bio[,2],"yr-1","Table 2.2.2"),
    z$input("maturity","maturity_at_age","proportion",NA,0:4,bio[,3],"proportion","Table 2.2.2"),
    survey(15,2004:2014,"Table 4.1.3.1, PDF p. 15","Echo West 17","summer",0:3),
    survey(14,2004:2014,"Table 4.1.2.2","Echo West 18","summer",0:3),
    survey(18,2015:2019,"Table 4.1.4.2","Echo L","summer",0:3),
    survey(19,2013:2019,"Table 4.1.5.3, commercial age-length key","Echo East","late summer",1:4),
    z$input("index","relative_biomass_index","index_scale",2003:2010,NA,
            rows(12:13,2003:2010,2)[,1],"native biomass index","Table 4.1.1.1.2",
            survey = "PELMON",season = "late summer",notes = "Total GSA 17 East. No age analysis."))
  img <- extract_plot(z$path,86,602,481)
  label <- "Figure 6.1.5.7, PDF p. 45"
  a4a <- function(type,measure,values,unit,note,...) {
    z$output(type,measure,years,values,unit,paste(label,measure,"panel"),notes = paste("Approximate a4a centreline.",note),
             source = "digitized",...)
  }
  ssb <- a4a("biomass","SSB",sardine_series(img,120:218,216,3e5/79.5,-3),"t",
             "January 1, ages 1+. One pixel about 3800 t.")
  stopifnot(abs(ssb$value[20] - 198600) < 3800, any(grepl("SSB= 198 600",z$lines(52),fixed = TRUE)))
  ssb[20,] <- z$output("biomass","SSB",2019,198600,"t","Section 8, PDF p. 52",
                       notes = "January 1, ages 1+. Printed value supersedes figure.")
  outputs <- rbind(
    ssb,
    a4a("recruitment","recruitment",sardine_series(img,10:107,105.7,9e7/76.8,-5),"thousand fish",
        "Model abundance scale inferred from catch.n. One pixel about 1.2 billion fish.",age = 0),
    a4a("catch","catch_biomass",sardine_series(img,231:329,326.8,1e5/95.3,-3),"t",
        "Fitted catch. One pixel about 1050 t."),
    a4a("mortality","Fbar",sardine_series(img,341:439,436.9,2/70,2),"yr-1",
        "One pixel about 0.03 per year.",ages = "1-3"))
  a <- z$assumption
  assumptions <- rbind(
    a("population","structure","a4a annual ages 0-4+, 2000-2019. Used for advice without benchmark status.","Sections 6.2 and 7"),
    a("F","process","Bivariate smooth of age and year with k=(3,10), ages 3 and 4 tied. Fbar ages 1-3.","PDF pp. 39-41"),
    a("N","process","Initial log numbers smooth over age with k=3. Recruitment an annual fixed factor.","PDF pp. 39-41"),
    a("M","schedule","Fixed unsexed age vector.","Table 2.2.2"),
    a("biology","spawning","January 1. No pre-spawning F or M. SSB equals age 1+ biomass.","PDF p. 28"),
    a("catch","age_key","Joint raised age matrix. Constant age-length key before 2015.","PDF pp. 24 and 50"),
    a("index","active_ages","Echo West 17 and 18 and Echo L ages 0-3. Echo East 1-4 with commercial key. PELMON total biomass.","PDF pp. 39-40, 49"),
    a("index","timing","Summer west and L, late summer east including PELMON. Exact offsets unresolved.","Section 4.1"),
    a("q","grouping","West 17 and 18 separate with 2007.5 break and 2+ shared. Echo L 1+ shared. East 2+ shared. PELMON constant.","PDF pp. 39-41"),
    a("observation","variance","Separate variance by series, constant across ages.","PDF pp. 39-41"))
  gfcm_records(z,inputs,outputs,assumptions)
}

added <- adriatic_sardine()

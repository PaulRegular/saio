# Read an embedded FlateDecode raster at native resolution. The zero-based
# stream offset and compressed length apply only to this exact PDF revision.
pacific_pdf_raster <- function(pdf, sha256, offset, bytes, width = 3200L,
                               height = 2400L, channels = 1L) {
  con <- file(pdf, "rb")
  on.exit(close(con))
  stopifnot(length(sha256) == 1L, as.character(openssl::sha256(con)) == sha256)
  seek(con, offset, origin = "start")
  pixels <- memDecompress(readBin(con, "raw", bytes), type = "gzip")
  stopifnot(length(pixels) == width * height * channels)
  if (channels == 1L) return(matrix(pixels, height, width, byrow = TRUE))
  aperm(array(pixels, c(channels, width, height)), c(3L, 2L, 1L))
}

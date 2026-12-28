# Readers and writers for geodetic control points: SINEX (IGS, SIRGAS, IERS),
# KML 2.2 (OGC), GeoJSON (RFC 7946), plus CSV, Excel and GPX through read_points().

.control_ext <- function(file) tolower(tools::file_ext(file))

#' Formats and providers for control points
#'
#' A table of the file formats and coordinate providers that
#' [read_control_points()] and [write_control_points()] understand, with the
#' coordinate convention of each and the published specification it follows.
#'
#' @return A data frame with `format`, `providers`, `coordinates`, `reader`,
#'   `writer` and `source`.
#' @examples
#' control_formats()
#' @export
control_formats <- function() {
  data.frame(
    format = c("SINEX 2.02", "KML 2.2", "GeoJSON (RFC 7946)", "CSV / Excel / GPX"),
    providers = c("IGS, SIRGAS-CON, IERS/ITRF services (weekly and multi-year solutions)",
                  "Google Earth, OGC clients, most web mapping tools",
                  "Web services (USGS, Wikidata, OpenStreetMap-based tools), GIS software",
                  "Any spreadsheet, total station export, handheld GNSS (GPX)"),
    coordinates = c("Geocentric X, Y, Z (ITRF) in metres; converted to geodetic on GRS 80",
                    "Longitude, latitude, altitude (WGS 84), decimal degrees and metres",
                    "Longitude, latitude (WGS 84) and optional height, decimal degrees",
                    "Columns Pt, Long, Lat (and h); East/North are read by read_points()"),
    reader = c("read_control_points()", "read_control_points()", "read_control_points()",
               "read_control_points()"),
    writer = c("(read only)", "write_control_points()", "write_control_points()",
               "write_control_points(format = 'csv')"),
    source = c("IERS/BKG, SINEX format v2.02 (https://www.ccivs.bkg.bund.de/data/sinex_v202.pdf)",
               "OGC KML 2.2; NRCan KML guidance (https://natural-resources.canada.ca/science-data/data-analysis/geospatial-data-tools-services/keyhole-markup-language-kml)",
               "IETF RFC 7946 (https://www.rfc-editor.org/rfc/rfc7946)",
               "GeodesiCL read_points() (see ?read_points)"),
    stringsAsFactors = FALSE
  )
}

# --- SINEX -------------------------------------------------------------------

#' @keywords internal
#' @noRd
.read_sinex <- function(file) {
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  start <- grep("^\\+SOLUTION/ESTIMATE", lines)
  end <- grep("^-SOLUTION/ESTIMATE", lines)
  if (!length(start) || !length(end)) {
    stop("No +SOLUTION/ESTIMATE block: this SINEX file has no station estimates.", call. = FALSE)
  }
  body <- lines[(start[1] + 1L):(end[1] - 1L)]
  body <- body[nzchar(trimws(body)) & !grepl("^\\*", body)]
  tok <- strsplit(trimws(body), "\\s+")
  tok <- tok[lengths(tok) >= 10L]
  tok <- Filter(function(t) t[2L] %in% c("STAX", "STAY", "STAZ"), tok)
  if (!length(tok)) stop("The SOLUTION/ESTIMATE block has no STAX/STAY/STAZ records.", call. = FALSE)
  key <- vapply(tok, function(t) paste(t[3L], t[4L], t[5L], sep = "|"), "")
  val <- vapply(tok, function(t) as.numeric(t[9L]), 0)
  sd <- vapply(tok, function(t) as.numeric(t[10L]), 0)
  type <- vapply(tok, function(t) t[2L], "")
  code <- vapply(tok, function(t) t[3L], "")
  pt <- vapply(tok, function(t) t[4L], "")
  soln <- vapply(tok, function(t) t[5L], "")
  epoch <- vapply(tok, function(t) t[6L], "")
  if (anyNA(val) || anyNA(sd)) stop("Non-numeric station estimate in the SINEX file.", call. = FALSE)
  # first solution of each station (code, point code, solution number)
  keys <- unique(key)
  out <- lapply(keys, function(k) {
    i <- which(key == k)
    get <- function(ty) val[i][type[i] == ty][1L]
    gs <- function(ty) sd[i][type[i] == ty][1L]
    c(X = get("STAX"), Y = get("STAY"), Z = get("STAZ"),
      sX = gs("STAX"), sY = gs("STAY"), sZ = gs("STAZ"))
  })
  first <- !duplicated(code[match(keys, key)])
  if (any(!first)) {
    warning("More than one solution for some stations: only the first is kept.", call. = FALSE)
  }
  M <- do.call(rbind, out)[first, , drop = FALSE]
  kk <- keys[first]
  codes <- vapply(strsplit(kk, "\\|"), `[`, "", 1L)
  p <- .ellipsoid_params("GRS80")
  g <- .xyz_to_llh(M[, "X"], M[, "Y"], M[, "Z"], p)
  data.frame(Pt = codes, Long = .wrap_pi(g$lon) * 180 / pi, Lat = g$lat * 180 / pi,
             h = g$h, X = M[, "X"], Y = M[, "Y"], Z = M[, "Z"],
             sX = M[, "sX"], sY = M[, "sY"], sZ = M[, "sZ"], stringsAsFactors = FALSE)
}

# --- KML ---------------------------------------------------------------------

#' @keywords internal
#' @noRd
.read_kml <- function(text) {
  text <- paste(text, collapse = "\n")
  pm <- regmatches(text, gregexpr("(?s)<Placemark\\b.*?</Placemark>", text, perl = TRUE))[[1L]]
  pts <- Filter(function(p) grepl("<Point", p, fixed = TRUE), pm)
  if (!length(pts)) stop("No Point placemarks found in the KML file.", call. = FALSE)
  tag <- function(p, t) {
    m <- regmatches(p, regexpr(paste0("(?s)<", t, ">.*?</", t, ">"), p, perl = TRUE))
    if (!length(m)) return(NA_character_)
    .xml_unescape(gsub(paste0("</?", t, ">"), "", m))
  }
  nm <- vapply(pts, tag, "", t = "name")
  co <- vapply(pts, tag, "", t = "coordinates")
  first <- vapply(strsplit(trimws(co), "\\s+"), `[`, "", 1L)
  parts <- strsplit(first, ",")
  data.frame(Pt = ifelse(is.na(nm), paste0("P", seq_along(nm)), nm),
             Long = as.numeric(vapply(parts, `[`, "", 1L)),
             Lat = as.numeric(vapply(parts, `[`, "", 2L)),
             h = as.numeric(vapply(parts, function(x) if (length(x) >= 3L) x[3L] else NA_character_, "")),
             stringsAsFactors = FALSE)
}

.xml_escape <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub("\"", "&quot;", x, fixed = TRUE)
  gsub("'", "&apos;", x, fixed = TRUE)
}

.json_escape <- function(x) {
  x <- gsub("\\", "\\\\", x, fixed = TRUE)
  x <- gsub("\"", "\\\"", x, fixed = TRUE)
  x <- gsub("\n", "\\n", x, fixed = TRUE)
  x <- gsub("\t", "\\t", x, fixed = TRUE)
  x
}

# --- GeoJSON -----------------------------------------------------------------

#' @keywords internal
#' @noRd
.read_geojson_points <- function(text) {
  obj <- .json_parse(text)
  feats <- obj$features
  if (is.null(feats) && identical(obj$type, "Feature")) feats <- list(obj)
  if (is.null(feats)) stop("The GeoJSON file has no features.", call. = FALSE)
  feats <- Filter(function(f) identical(f$geometry$type, "Point"), feats)
  if (!length(feats)) stop("No Point features found in the GeoJSON file.", call. = FALSE)
  nm <- vapply(feats, function(f) {
    p <- f$properties
    v <- if (!is.null(p$name)) p$name else if (!is.null(p$Pt)) p$Pt else if (!is.null(p$id)) p$id else NULL
    if (is.null(v)) NA_character_ else as.character(v)
  }, "")
  data.frame(Pt = ifelse(is.na(nm), paste0("P", seq_along(nm)), nm),
             Long = vapply(feats, function(f) .jnum(f$geometry$coordinates[1L]), 0),
             Lat = vapply(feats, function(f) .jnum(f$geometry$coordinates[2L]), 0),
             h = vapply(feats, function(f) .jnum(f$geometry$coordinates[3L]), 0),
             stringsAsFactors = FALSE)
}

# --- public reader and writer ------------------------------------------------

#' Read geodetic control points
#'
#' Reads control points (station names with geodetic coordinates) from the
#' formats used by providers and GIS tools: SINEX station solutions (IGS,
#' SIRGAS-CON, IERS), KML, GeoJSON, CSV, Excel and GPX.
#'
#' @param file Path to the file.
#' @param format `"auto"` (from the file extension), `"sinex"`, `"kml"`,
#'   `"geojson"`, `"csv"`, `"xlsx"` or `"gpx"`.
#' @return A data frame with `Pt`, `Long`, `Lat` (decimal degrees, WGS 84 for
#'   KML, GeoJSON, CSV and GPX; GRS 80 for SINEX, whose ITRF coordinates are
#'   converted from X, Y, Z), `h` (metres, `NA` if missing) and, for SINEX, the
#'   geocentric `X`, `Y`, `Z` and their standard deviations `sX`, `sY`, `sZ`.
#'   Coordinates keep full precision (unlike [read_points()], which rounds to
#'   `digits`).
#' @details SINEX coordinates are ITRF (IGS, SIRGAS) positions; ITRF and the
#'   SIRGAS 2000 datum agree to about a centimetre, so the result can be used as
#'   `input_datum = "SIRGAS2000"` in [control_network()] for most purposes.
#'   Velocities and the reference epoch in the file are not applied.
#' @references
#'   Blewitt, G. et al. / IERS: SINEX format v2.02 (2006),
#'   <https://www.ccivs.bkg.bund.de/data/sinex_v202.pdf>
#'   OGC KML 2.2 and NRCan guidance: <https://natural-resources.canada.ca/science-data/data-analysis/geospatial-data-tools-services/keyhole-markup-language-kml>
#'   IETF RFC 7946 (GeoJSON): <https://www.rfc-editor.org/rfc/rfc7946>
#' @seealso [write_control_points()], [control_formats()], [control_network()]
#' @examples
#' f <- system.file("extdata", "control_sample.kml", package = "GeodesiCL")
#' read_control_points(f)
#' @export
read_control_points <- function(file, format = c("auto", "sinex", "kml", "geojson", "csv", "xlsx", "gpx")) {
  format <- match.arg(format)
  if (!is.character(file) || length(file) != 1L || !file.exists(file)) {
    stop("File not found: ", file, call. = FALSE)
  }
  if (format == "auto") {
    ext <- .control_ext(file)
    format <- switch(ext, snx = , sinex = "sinex", kml = "kml", geojson = , json = "geojson",
                     csv = , txt = "csv", xlsx = "xlsx", gpx = "gpx",
                     stop("Cannot tell the format from '", ext, "'; set `format`.", call. = FALSE))
  }
  out <- switch(format,
    sinex = .read_sinex(file),
    kml = .read_kml(readLines(file, warn = FALSE, encoding = "UTF-8")),
    geojson = .read_geojson_points(readChar(file, file.info(file)$size, useBytes = TRUE)),
    csv = , xlsx = , gpx = {
      p <- read_points(file, digits = 9)
      if (!all(c("Long", "Lat") %in% names(p))) {
        stop("The file has no longitude and latitude columns (East/North only). ",
             "Convert it to geographic coordinates first.", call. = FALSE)
      }
      if (!"h" %in% names(p)) p$h <- NA_real_
      p[, c("Pt", "Long", "Lat", "h")]
    }
  )
  rownames(out) <- NULL
  out
}

#' Write geodetic control points
#'
#' Writes control points to KML 2.2, GeoJSON (RFC 7946) or CSV, in WGS 84.
#'
#' @param x Data frame with `Pt`, `Long`, `Lat` and optionally `h` (metres).
#' @param file Output path.
#' @param format `"auto"` (from the extension), `"kml"`, `"geojson"` or `"csv"`.
#' @return Invisibly, `file`.
#' @seealso [read_control_points()], [control_formats()]
#' @examples
#' cp <- data.frame(Pt = c("CL-01", "CL-02"), Long = c(-70.6, -70.5),
#'                  Lat = c(-33.45, -33.4), h = c(550, 610))
#' out <- tempfile(fileext = ".kml")
#' write_control_points(cp, out)
#' read_control_points(out)
#' @export
write_control_points <- function(x, file, format = c("auto", "kml", "geojson", "csv")) {
  format <- match.arg(format)
  if (!all(c("Pt", "Long", "Lat") %in% names(x))) stop("`x` needs Pt, Long and Lat.", call. = FALSE)
  if (any(!is.finite(x$Long) | !is.finite(x$Lat))) stop("Coordinates must be finite.", call. = FALSE)
  if (format == "auto") {
    ext <- .control_ext(file)
    format <- switch(ext, kml = "kml", geojson = , json = "geojson", csv = "csv",
                     stop("Cannot tell the format from '", ext, "'; set `format`.", call. = FALSE))
  }
  h <- if ("h" %in% names(x)) ifelse(is.na(x$h), 0, x$h) else rep(0, nrow(x))
  nm <- as.character(x$Pt)
  coord <- paste0(format(x$Long, digits = 12, trim = TRUE), ",",
                  format(x$Lat, digits = 12, trim = TRUE), ",",
                  format(h, digits = 10, trim = TRUE))
  if (format == "csv") {
    utils::write.csv(data.frame(Pt = nm, Long = x$Long, Lat = x$Lat, h = h), file, row.names = FALSE)
    return(invisible(file))
  }
  if (format == "kml") {
    txt <- c('<?xml version="1.0" encoding="UTF-8"?>',
             '<kml xmlns="http://www.opengis.net/kml/2.2"><Document>',
             paste0("<Placemark><name>", .xml_escape(nm), "</name><Point><coordinates>",
                    coord, "</coordinates></Point></Placemark>"),
             "</Document></kml>")
  } else {
    feats <- paste0('{"type":"Feature","properties":{"name":"', .json_escape(nm),
                    '"},"geometry":{"type":"Point","coordinates":[', coord, "]}}")
    txt <- c('{"type":"FeatureCollection","features":[', paste(feats, collapse = ",\n"), "]}")
  }
  writeLines(txt, file, useBytes = TRUE)
  invisible(file)
}

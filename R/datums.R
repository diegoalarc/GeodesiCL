# Default Earth radius used by the reductions and levelling functions.
# Change it for the whole session with
#   options(GeodesiCL.radius = 6378137)
# or for a single call with the `radius` argument.
.geo_radius <- function() {
  r <- getOption("GeodesiCL.radius", .R_MEAN)
  if (!is.numeric(r) || length(r) != 1L || !is.finite(r) || r <= 0) {
    stop("option 'GeodesiCL.radius' must be a single positive number (metres).", call. = FALSE)
  }
  r
}

# ---- built-in datums -------------------------------------------------------
# Each datum is defined by its ellipsoid (a name in `Ellipsoids`) and a
# geocentric Helmert transformation to WGS84 (position vector convention,
# rotations in arc-seconds, scale in ppm), as published in the EPSG dataset.

.builtin_datums <- function() {
  mk <- function(name, ellipsoid, p = c(0, 0, 0, 0, 0, 0, 0), epsg, area, accuracy, desc) {
    list(name = name, ellipsoid = ellipsoid,
         helmert = c(dX = p[1], dY = p[2], dZ = p[3], rX = p[4], rY = p[5], rZ = p[6], s = p[7]),
         epsg = epsg, area = area, accuracy = accuracy, description = desc)
  }
  list(
    WGS84 = mk("WGS84", "WGS84", epsg = 4326, area = "World",
               accuracy = "reference", desc = "World Geodetic System 1984"),
    SIRGAS2000 = mk("SIRGAS2000", "GRS80", epsg = 4674,
                    area = "South America (onshore and offshore)", accuracy = "1 m",
                    desc = "SIRGAS 2000 (GRS 80); identical to WGS84 within about 1 m"),
    PSAD56 = mk("PSAD56", "PSAD56", p = c(-288, 175, -376, 0, 0, 0, 0), epsg = 1201,
                area = "Bolivia; Chile north of 43 30' S; Ecuador; Guyana; Peru; Venezuela",
                accuracy = "42 m",
                desc = "Provisional South American 1956, generic transformation (EPSG:1201)"),
    `PSAD56-CL-N` = mk("PSAD56-CL-N", "PSAD56", p = c(-302, 272, -360, 0, 0, 0, 0), epsg = 6971,
                       area = "Chile onshore, north of 26 S", accuracy = "17 m",
                       desc = "PSAD56 to WGS84, Chile north of 26 S (EPSG:6971)"),
    `PSAD56-CL-C` = mk("PSAD56-CL-C", "PSAD56", p = c(-328, 340, -329, 0, 0, 0, 0), epsg = 6972,
                       area = "Chile onshore, 26 S to 36 S", accuracy = "17 m",
                       desc = "PSAD56 to WGS84, Chile between 26 S and 36 S (EPSG:6972)"),
    `PSAD56-CL-S` = mk("PSAD56-CL-S", "PSAD56", p = c(-352, 403, -287, 0, 0, 0, 0), epsg = 6973,
                       area = "Chile onshore, 36 S to 43 30' S", accuracy = "17 m",
                       desc = "PSAD56 to WGS84, Chile between 36 S and 43 30' S (EPSG:6973)")
  )
}

.datum_aliases <- function(key) {
  switch(key,
    "4326" = "WGS84", "WGS1984" = "WGS84",
    "4674" = "SIRGAS2000", "SIRGAS" = "SIRGAS2000", "SIRGAS2000" = "SIRGAS2000",
    "4248" = "PSAD56", "PSAD1956" = "PSAD56", "PSAD1956PROVISIONAL" = "PSAD56",
    "PSADCHILENORTE" = "PSAD56-CL-N", "PSAD56CLN" = "PSAD56-CL-N",
    "PSADCHILECENTRO" = "PSAD56-CL-C", "PSAD56CLC" = "PSAD56-CL-C",
    "PSADCHILESUR" = "PSAD56-CL-S", "PSAD56CLS" = "PSAD56-CL-S",
    "6971" = "PSAD56-CL-N", "6972" = "PSAD56-CL-C", "6973" = "PSAD56-CL-S",
    "1201" = "PSAD56",
    key)
}

#' Define or look up the datum of a set of coordinates.
#'
#' A datum combines a reference ellipsoid with a shift to WGS84. The UTM and
#' geographic functions accept a datum by name (see [datum_info()]), or a
#' datum made here with `make_datum()`. Use `make_datum()` for a local
#' realisation such as SIRGAS-Chile, for another national datum, or for a
#' projection on any ellipsoid in [Ellipsoids] without a datum shift.
#'
#' The shift is a geocentric Helmert transformation (position vector
#' convention, as in EPSG Guidance Note 7-2). Translations are in metres,
#' rotations in arc-seconds and the scale change in parts per million. To
#' convert to WGS84, the parameters are applied as published; to convert from
#' WGS84, the exact inverse is used.
#'
#' @param name Name of the datum (used in messages and output).
#' @param ellipsoid Ellipsoid: a name or row number of [Ellipsoids].
#' @param dX,dY,dZ Translations to WGS84, metres. DEFAULT: 0
#' @param rX,rY,rZ Rotations to WGS84, arc-seconds. DEFAULT: 0
#' @param scale_ppm Scale change to WGS84, parts per million. DEFAULT: 0
#' @param description Optional text describing the datum and its source.
#'
#' @return An object of class `geodesicl_datum`: a list with the ellipsoid and
#'   the seven Helmert parameters.
#' @export
#' @references EPSG Geodetic Parameter Dataset, Guidance Note 7-2 (OGP
#'   Publication 373-7-2), method 9606 (position vector). Transformation values
#'   for PSAD56 and SIRGAS 2000 from the EPSG dataset (operations EPSG:1201,
#'   EPSG:6971, EPSG:6972, EPSG:6973) and the CRS EPSG:4674, as distributed with PROJ.
#' @seealso [datum_info()], [LongLatToUTM()], [UTMtoLongLat()]
#' @examples
#' # A local datum with the translations of a survey adjustment
#' mi_datum <- make_datum("LOCAL-SURVEY", ellipsoid = "GRS80",
#'                        dX = 10.5, dY = -20.25, dZ = 7.75)
#' LongLatToUTM(data.frame(Pt = "a", Long = -71.312457, Lat = -33.6417),
#'              crs = mi_datum)
#' # The ellipsoid only, without any datum shift
#' make_datum("clrk66-plain", ellipsoid = "clrk66")
make_datum <- function(name, ellipsoid, dX = 0, dY = 0, dZ = 0,
                       rX = 0, rY = 0, rZ = 0, scale_ppm = 0, description = "") {
  if (!is.character(name) || length(name) != 1L || !nzchar(name)) {
    stop("`name` must be a single non-empty string.", call. = FALSE)
  }
  .ellipsoid_params(ellipsoid)  # validates the ellipsoid
  vals <- c(dX, dY, dZ, rX, rY, rZ, scale_ppm)
  if (any(!is.finite(vals))) stop("Datum parameters must be finite numbers.", call. = FALSE)
  structure(list(
    name = name,
    ellipsoid = ellipsoid,
    helmert = c(dX = dX, dY = dY, dZ = dZ, rX = rX, rY = rY, rZ = rZ, s = scale_ppm),
    epsg = NA_integer_,
    area = "user defined",
    accuracy = "user defined",
    description = description
  ), class = "geodesicl_datum")
}

#' @export
print.geodesicl_datum <- function(x, ...) {
  cat("<datum ", x$name, "> ellipsoid: ", x$ellipsoid, "\n", sep = "")
  h <- x$helmert
  cat(sprintf("  to WGS84: dX=%g dY=%g dZ=%g rX=%g rY=%g rZ=%g s=%g\n",
              h[1], h[2], h[3], h[4], h[5], h[6], h[7]))
  if (nzchar(x$description)) cat("  ", x$description, "\n", sep = "")
  invisible(x)
}

#' List the built-in datums.
#'
#' @return A data frame with the datum name, the ellipsoid, the EPSG code of
#'   the transformation, the area of use, the typical accuracy and the
#'   description. Use any `name` in the `crs` or `input_datum` arguments of
#'   [LongLatToUTM()] and [UTMtoLongLat()].
#' @export
#' @examples
#' datum_info()
datum_info <- function() {
  d <- .builtin_datums()
  data.frame(
    name = vapply(d, `[[`, character(1), "name"),
    ellipsoid = vapply(d, `[[`, character(1), "ellipsoid"),
    EPSG = vapply(d, function(x) as.integer(x$epsg), integer(1)),
    area = vapply(d, `[[`, character(1), "area"),
    accuracy = vapply(d, `[[`, character(1), "accuracy"),
    description = vapply(d, `[[`, character(1), "description"),
    row.names = NULL, stringsAsFactors = FALSE
  )
}

# Internal: turn a datum name, EPSG number or geodesicl_datum into a datum object.
.resolve_datum <- function(x) {
  if (inherits(x, "geodesicl_datum")) return(x)
  if (is.numeric(x) && length(x) == 1L) x <- as.character(as.integer(x))
  if (!is.character(x) || length(x) != 1L) {
    stop("A datum must be a name (see datum_info()), an EPSG code or a datum made with make_datum().",
         call. = FALSE)
  }
  key <- toupper(gsub("[^A-Za-z0-9]", "", x))
  key <- .datum_aliases(key)
  reg <- .builtin_datums()
  hit <- names(reg)[toupper(gsub("[^A-Za-z0-9]", "", names(reg))) == toupper(gsub("[^A-Za-z0-9]", "", key))]
  if (!length(hit)) {
    stop("Unknown datum '", x, "'. See datum_info() for the built-in datums, ",
         "or define one with make_datum().", call. = FALSE)
  }
  d <- reg[[hit[1L]]]
  structure(list(name = d$name, ellipsoid = d$ellipsoid, helmert = d$helmert,
                 epsg = d$epsg, area = d$area, accuracy = d$accuracy,
                 description = d$description), class = "geodesicl_datum")
}

# Internal: apply the position-vector Helmert transformation (datum -> WGS84).
.helmert_forward <- function(X, Y, Z, h) {
  asec <- pi / (180 * 3600)
  rx <- h[["rX"]] * asec; ry <- h[["rY"]] * asec; rz <- h[["rZ"]] * asec
  s <- h[["s"]] * 1e-6
  list(X = h[["dX"]] + (1 + s) * (X - rz * Y + ry * Z),
       Y = h[["dY"]] + (1 + s) * (rz * X + Y - rx * Z),
       Z = h[["dZ"]] + (1 + s) * (-ry * X + rx * Y + Z))
}

# Internal: exact inverse of .helmert_forward (WGS84 -> datum), by iteration.
# Each pass divides by (1 + s) and removes the rotation term, which is of
# order 1e-5 for arc-second rotations, so a few passes reach machine precision.
.helmert_inverse <- function(X, Y, Z, h) {
  asec <- pi / (180 * 3600)
  rx <- h[["rX"]] * asec; ry <- h[["rY"]] * asec; rz <- h[["rZ"]] * asec
  s <- h[["s"]] * 1e-6
  tx <- X - h[["dX"]]; ty <- Y - h[["dY"]]; tz <- Z - h[["dZ"]]
  x <- tx / (1 + s); y <- ty / (1 + s); z <- tz / (1 + s)
  for (i in 1:6) {
    # Omega * (x, y, z) with R = I + Omega
    ox <- -rz * y + ry * z
    oy <- rz * x - rx * z
    oz <- -ry * x + rx * y
    x <- tx / (1 + s) - ox
    y <- ty / (1 + s) - oy
    z <- tz / (1 + s) - oz
  }
  list(X = x, Y = y, Z = z)
}

# Internal: move geodetic coordinates (radians, metres) from one datum to another.
# Returns list(lat, lon, h) in radians/metres on the target ellipsoid.
.datum_shift_llh <- function(lat, lon, h, from, to) {
  p_from <- .ellipsoid_params(from$ellipsoid)
  p_to <- .ellipsoid_params(to$ellipsoid)
  same <- identical(from$name, to$name) ||
    (from$ellipsoid == to$ellipsoid && all(from$helmert == 0) && all(to$helmert == 0))
  if (same) return(list(lat = lat, lon = lon, h = h))
  xyz <- .llh_to_xyz(lat, lon, h, p_from)
  w <- if (all(from$helmert == 0)) xyz else .helmert_forward(xyz$X, xyz$Y, xyz$Z, from$helmert)
  t <- if (all(to$helmert == 0)) w else .helmert_inverse(w$X, w$Y, w$Z, to$helmert)
  g <- .xyz_to_llh(t$X, t$Y, t$Z, p_to)
  list(lat = g$lat, lon = g$lon, h = g$h)
}

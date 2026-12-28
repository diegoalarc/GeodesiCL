# Anchored coordinates: a known point stored on a named datum, which can be
# expressed on any other datum and used as the fixed reference of a net.

#' Anchor a known coordinate to a datum
#'
#' Stores a known point (for example a geodetic monument or a control point
#' published on PSAD56 or SIRGAS 2000) together with the datum it belongs to.
#' The point is converted to WGS84 once, so it can be expressed on any other
#' datum with [anchor_on_datum()] or used as the fixed reference of a
#' [geodesic_net()].
#'
#' @param name Name of the point.
#' @param Long,Lat Longitude and latitude in decimal degrees, on `datum`.
#' @param h Ellipsoidal height in metres on `datum`. DEFAULT: 0
#' @param datum The datum of the coordinates: a name from [datum_info()], an
#'   EPSG code, or a datum made with [make_datum()]. DEFAULT: 4326 (WGS84)
#' @param description Optional text (monument code, source, epoch).
#'
#' @details Coordinates of a regional PSAD56 datum must be given with the
#'   regional set that matches the location (`"PSAD56-CL-N"`, `"PSAD56-CL-C"`
#'   or `"PSAD56-CL-S"`); the generic `"PSAD56"` is about 42 m accurate.
#'   Epochs (plate motion of SIRGAS, velocities) are not modelled.
#'
#' @return An object of class `geodesicl_anchor`.
#' @seealso [anchor_on_datum()], [geodesic_net()], [datum_info()]
#' @examples
#' # A control point published on WGS84 and expressed on PSAD56 (zone 19 south)
#' a <- anchor_coordinate("CL-01", Long = -71.312457, Lat = -33.6417, datum = 4326)
#' a
#' anchor_on_datum(a, "PSAD56-CL-C")
#' @export
anchor_coordinate <- function(name, Long, Lat, h = 0, datum = 4326, description = "") {
  if (!is.character(name) || length(name) != 1L || !nzchar(name)) {
    stop("`name` must be a single non-empty string.", call. = FALSE)
  }
  if (length(Long) != 1L || length(Lat) != 1L || length(h) != 1L) {
    stop("`Long`, `Lat` and `h` must each be a single number.", call. = FALSE)
  }
  .check_lat(Lat); .check_lon(Long)
  if (!is.finite(Long) || !is.finite(Lat) || !is.finite(h)) {
    stop("`Long`, `Lat` and `h` must be finite numbers.", call. = FALSE)
  }
  from <- .resolve_datum(datum)
  w <- .datum_shift_llh(Lat * pi / 180, Long * pi / 180, h, from, .resolve_datum(4326))
  structure(list(
    name = name,
    Long = as.numeric(Long), Lat = as.numeric(Lat), h = as.numeric(h),
    datum = from,
    wgs84 = c(Long = as.numeric(.wrap_pi(w$lon) * 180 / pi),
              Lat = as.numeric(w$lat * 180 / pi),
              h = as.numeric(w$h)),
    description = description
  ), class = "geodesicl_anchor")
}

#' @export
print.geodesicl_anchor <- function(x, ...) {
  cat("<anchor ", x$name, "> on datum ", x$datum$name, "\n", sep = "")
  cat(sprintf("  Long %.9f  Lat %.9f  h %.3f m\n", x$Long, x$Lat, x$h))
  cat(sprintf("  WGS84: Long %.9f  Lat %.9f  h %.3f m\n",
              x$wgs84[["Long"]], x$wgs84[["Lat"]], x$wgs84[["h"]]))
  if (nzchar(x$description)) cat("  ", x$description, "\n", sep = "")
  invisible(x)
}

#' Express an anchored coordinate on another datum
#'
#' @param anchor An object from [anchor_coordinate()].
#' @param datum Target datum (name, EPSG code or [make_datum()] object).
#' @param digits Digits to round the output to. DEFAULT: 4
#' @return A one-row data frame with `Pt`, `Long`, `Lat`, `h` (on `datum`),
#'   `East`, `North` (UTM metres on `datum`), `zone_hemisphere` and `datum`.
#' @seealso [anchor_coordinate()], [LongLatToUTM()]
#' @examples
#' a <- anchor_coordinate("CL-01", -71.312457, -33.6417, datum = 4326)
#' anchor_on_datum(a, "SIRGAS2000")
#' @export
anchor_on_datum <- function(anchor, datum, digits = 4) {
  if (!inherits(anchor, "geodesicl_anchor")) stop("`anchor` must come from anchor_coordinate().", call. = FALSE)
  .check_digits(digits)
  to <- .resolve_datum(datum)
  g <- .datum_shift_llh(anchor$wgs84[["Lat"]] * pi / 180, anchor$wgs84[["Long"]] * pi / 180,
                        anchor$wgs84[["h"]], .resolve_datum(4326), to)
  long <- .wrap_pi(g$lon) * 180 / pi
  lat <- g$lat * 180 / pi
  utm <- LongLatToUTM(data.frame(Pt = anchor$name, Long = anchor$wgs84[["Long"]],
                                 Lat = anchor$wgs84[["Lat"]], stringsAsFactors = FALSE),
                      crs = to, digits = digits)
  data.frame(Pt = anchor$name, Long = round(long, 9), Lat = round(lat, 9),
             h = round(g$h, digits), East = utm$East, North = utm$North,
             zone_hemisphere = utm$zone_hemisphere, datum = to$name,
             stringsAsFactors = FALSE)
}

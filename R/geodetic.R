# Default sphere radius for the small-distance reductions (IUGG mean radius,
# 6371008.7714 m; see Wikipedia "GRS 80").
.R_MEAN <- 6371008.7714

# Internal: geodetic (lat, lon in radians, h) -> geocentric X, Y, Z.
.llh_to_xyz <- function(lat, lon, h, p) {
  N <- p$a / sqrt(1 - p$e2 * sin(lat)^2)
  list(
    X = (N + h) * cos(lat) * cos(lon),
    Y = (N + h) * cos(lat) * sin(lon),
    Z = (N * (1 - p$e2) + h) * sin(lat)
  )
}

# Internal: geocentric X, Y, Z -> geodetic (lat, lon in radians, h in metres).
# Fixed-point iteration on the latitude (Bowring 1976 starting value, then
# the exact relation of Hofmann-Wellenhof & Moritz 2006, eq. 5-27); converges
# to machine precision in a few steps and is valid at the poles.
.xyz_to_llh <- function(X, Y, Z, p) {
  a <- p$a; e2 <- p$e2
  pp <- sqrt(X^2 + Y^2)
  lat <- atan2(Z, pp * (1 - e2))
  for (i in seq_len(30L)) {
    W <- sqrt(1 - e2 * sin(lat)^2)
    N <- a / W
    h <- pp * cos(lat) + Z * sin(lat) - a * W
    lat_new <- atan2(Z, pp * (1 - e2 * N / (N + h)))
    delta <- max(abs(lat_new - lat), na.rm = TRUE)
    lat <- lat_new
    if (!is.finite(delta) || delta < 1e-15) break
  }
  N <- a / sqrt(1 - e2 * sin(lat)^2)
  h <- pp * cos(lat) + Z * sin(lat) - a * sqrt(1 - e2 * sin(lat)^2)
  list(lat = lat, lon = atan2(Y, X), h = h, N = N)
}

#' To convert from Geographic coordinate to Cartesian coordinate.
#'
#' With this function it is possible to convert from geodetic coordinates
#' (longitude, latitude, ellipsoidal height) to geocentric Cartesian
#' coordinates (X, Y, Z) and obtain the decimal precision that you assign.
#'
#' @param a Selection of Ellipsoid: row number of [Ellipsoids] or a name such
#'   as `"GRS80"`. Example: `5` or `"GRS80"`.
#' @param longlat_df Point name, longitude and latitude in decimal degrees
#'   (use [sexagesimal()] to convert), and ellipsoidal height, as a data frame
#'   with columns in this order.
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A data frame with columns `Pt`, `X`, `Y`, `Z` (metres).
#' @export
#' @references Hofmann-Wellenhof, B. & Moritz, H. (2006). Physical Geodesy,
#'   Section 5.2.
#' @examples
#' longlat_df <- data.frame(Pt = "St1",
#'                          Long = sexagesimal(-71, 18, 44.86475),
#'                          Lat = sexagesimal(-33, 38, 30.123456),
#'                          h = 31.885)
#' cartesian("GRS80", longlat_df, digits = 4)
cartesian <- function(a, longlat_df, digits = 4) {
  .check_digits(digits)
  p <- .ellipsoid_params(a)
  lon <- .num_col(longlat_df, 2)
  lat <- .num_col(longlat_df, 3)
  h <- .num_col(longlat_df, 4)
  .check_lat(lat); .check_lon(lon)
  xyz <- .llh_to_xyz(lat * pi / 180, lon * pi / 180, h, p)
  data.frame(
    Pt = .pt_col(longlat_df),
    X = round(xyz$X, digits),
    Y = round(xyz$Y, digits),
    Z = round(xyz$Z, digits),
    stringsAsFactors = FALSE
  )
}

#' To convert from Cartesian coordinate to Geographic coordinate.
#'
#' With this function it is possible to convert geocentric Cartesian
#' coordinates (X, Y, Z) to geodetic longitude, latitude and ellipsoidal
#' height, with the decimal precision that you assign. The iteration is
#' vectorised and works for every quadrant of longitude and at the poles.
#'
#' @param a Selection of Ellipsoid: row number of [Ellipsoids] or a name.
#' @param XYZ_df Point name, X, Y and Z (metres) as a data frame, in this
#'   order.
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A data frame with columns `Pt`, `Lat`, `Lon` (decimal degrees) and
#'   `H` (ellipsoidal height, metres).
#' @export
#' @references Bowring, B. R. (1976). Transformation from spatial to
#'   geographical coordinates. Survey Review 23(181), 323-327.
#' @examples
#' XYZ_df <- data.frame(Pt = "St1", X = 1711591.78090565,
#'                      Y = -5060304.1659587, Z = -3473256.69328603)
#' geodesic(5, XYZ_df, digits = 4)
geodesic <- function(a, XYZ_df, digits = 4) {
  .check_digits(digits)
  p <- .ellipsoid_params(a)
  llh <- .xyz_to_llh(.num_col(XYZ_df, 2), .num_col(XYZ_df, 3),
                     .num_col(XYZ_df, 4), p)
  data.frame(
    Pt = .pt_col(XYZ_df),
    Lat = round(llh$lat * 180 / pi, digits),
    Lon = round(llh$lon * 180 / pi, digits),
    H = round(llh$h, digits),
    stringsAsFactors = FALSE
  )
}

#' Reduction of the horizontal distance to the Ellipsoid.
#'
#' Reduces a horizontal (ground) distance to the ellipsoid, using
#' \eqn{S = D \, R / (R + h)}, where \eqn{h} is the ellipsoidal height of the
#' line and \eqn{R} a mean radius. The column `Kh(h)` is the factor
#' \eqn{(R + h) / R} used for the reduction.
#'
#' @param Data_fm Point name, Ellipsoidal height and Horizontal distance as a
#'   data frame, in this order.
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#' @param radius Mean Earth radius in metres. DEFAULT:
#'   `getOption("GeodesiCL.radius", 6371008.7714)` (the IUGG mean radius).
#'   The original release used 6378000.
#'
#' @return A data frame with columns `Pt`, `Kh(h)` and `GEODESIC DISTANCE`.
#' @export
#' @examples
#' Ellips_Horzdist_df <- data.frame(Pt = "St1", h = 2500, Dhz = 728.5)
#' geodis(Ellips_Horzdist_df, digits = 4)
geodis <- function(Data_fm, digits = 4, radius = .geo_radius()) {
  .check_digits(digits)
  h <- .num_col(Data_fm, 2)
  D <- .num_col(Data_fm, 3)
  kh <- (radius + h) / radius
  data.frame(
    Pt = .pt_col(Data_fm),
    `Kh(h)` = round(kh, digits),
    `GEODESIC DISTANCE` = round(D / kh, digits),
    check.names = FALSE,
    stringsAsFactors = FALSE
  )
}

#' Rope reduction to elliptical arch.
#'
#' Computes the difference between the arc of a circle and its chord
#' (the "arch" correction) for a chord `x`, using
#' \eqn{S - C \approx C^3 / (24 R^2)}, and the same difference expressed in
#' parts per million of the chord, \eqn{(S - C)/C \times 10^6}.
#'
#' @param x Rope (chord length) in metres.
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#' @param radius Radius of the sphere in metres. DEFAULT: `getOption("GeodesiCL.radius", 6371008.7714)`.
#'
#' @return A data frame with columns `ARCO (S)` (metres) and `PPM`.
#' @note In release 1.0.1 the denominator was 100 times too large and the ppm
#'   column was the metre value multiplied by 10^6, not the ratio to the chord.
#' @export
#' @details The approximation follows from the exact relation between arc and
#'   chord of a circle of radius `R`: \eqn{S = 2R\arcsin(C/2R)}. Expanding the
#'   arcsine gives \eqn{S = C + C^3/(24R^2) + O(C^5)}, so the term shown here
#'   is the first-order correction (a derivation, not a tabulated value).
#' @examples
#' arch(50000)
#' arch(c(1000, 5000, 50000))
arch <- function(x, digits = 4, radius = .geo_radius()) {
  .check_digits(digits)
  x <- as.numeric(x)
  arco <- x^3 / (24 * radius^2)
  ppm <- arco / x * 1e6
  data.frame(`ARCO (S)` = round(arco, digits), PPM = round(ppm, digits),
             check.names = FALSE)
}

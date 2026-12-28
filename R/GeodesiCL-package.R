#' GeodesiCL: Geometric Geodesy and Topography Functions
#'
#' Geometric geodesy and topography tools for surveyors, geographers and
#' engineers: reference ellipsoids, degrees-minutes-seconds conversion,
#' geodetic and Cartesian coordinates, Transverse Mercator and UTM projections
#' (forward and inverse, with grid convergence and scale), scale and elevation
#' factors, distance reduction, leveling corrections, plane coordinate
#' geometry, Vincenty geodesics and Helmert datum transformations.
#'
#' The package is written in base R only; it depends on no other CRAN package.
#' Start with [ellipsoid_info()], [sexagesimal()], [LongLatToUTM()] and
#' [UTMtoLongLat()].
#'
#' @keywords internal
#' @references
#' \itemize{
#'   \item Karney, C. F. F. (2011). Transverse Mercator with an accuracy of a
#'     few nanometers. J. Geodesy 85(8):475-485.
#'   \item Vincenty, T. (1975). Direct and inverse solutions of geodesics on the
#'     ellipsoid with application of nested equations. Survey Review
#'     23(176):88-93.
#'   \item Bowring, B. R. (1976). Transformation from spatial to geographical
#'     coordinates. Survey Review 23(181):323-327.
#'   \item OGP (2012). EPSG Guidance Note 7-2, Coordinate Conversions and
#'     Transformations including Formulas.
#'   \item Snyder, J. P. (1987). Map Projections: A Working Manual. USGS
#'     Professional Paper 1395.
#' }
"_PACKAGE"

utils::globalVariables(c("Ellipsoids", "Sin_1"))

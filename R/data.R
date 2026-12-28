#' Reference ellipsoids
#'
#' Parameters of the reference ellipsoids used by the package, including the
#' Helmert-type coefficients used for meridian arcs. Select a row by number or
#' by the name in column `Ellipsoids` (see [ellipsoid_info()]).
#'
#' Version 2.0.0 corrects the flattening of seven ellipsoids (`mod_airy`,
#' `clrk66`, `new_intl`, `plessis`, `SEasia`, `walbeck` and the normal sphere),
#' whose values had been taken from the semi-minor axis `b` instead of the
#' inverse flattening `1/f`. See NEWS.md.
#'
#' @format A data frame with 48 rows and 20 columns:
#' \describe{
#'  \item{Description}{Name of each ellipsoid.}
#'  \item{Ellipsoids}{Short identifier of each ellipsoid (for example `WGS84`).}
#'  \item{a}{Semi-major axis, metres.}
#'  \item{1/f}{Inverse flattening (NA for the sphere).}
#'  \item{f}{Flattening, \eqn{(a - b)/a}.}
#'  \item{b}{Semi-minor axis, metres.}
#'  \item{e^2}{First eccentricity squared, \eqn{1 - b^2/a^2}.}
#'  \item{e'^2}{Second eccentricity squared, \eqn{a^2/b^2 - 1}.}
#'  \item{A}{Meridian-arc coefficient \eqn{A_0}.}
#'  \item{B}{Meridian-arc coefficient \eqn{A_2}.}
#'  \item{C}{Meridian-arc coefficient \eqn{A_4}.}
#'  \item{D}{Meridian-arc coefficient \eqn{A_6}.}
#'  \item{E}{Meridian-arc coefficient \eqn{A_8}.}
#'  \item{F}{Meridian-arc coefficient \eqn{A_{10}}.}
#'  \item{Alfa}{Meridian-arc term, per degree of latitude.}
#'  \item{Beta}{Meridian-arc term, \eqn{\sin 2\varphi} multiplier.}
#'  \item{Gamma}{Meridian-arc term, \eqn{\sin 4\varphi} multiplier.}
#'  \item{Delta}{Meridian-arc term, \eqn{\sin 6\varphi} multiplier.}
#'  \item{Epsilon}{Meridian-arc term, \eqn{\sin 8\varphi} multiplier.}
#'  \item{Zeta}{Meridian-arc term, \eqn{\sin 10\varphi} multiplier.}
#' }
#' @source Ellipsoid definitions from the PROJ `pj_ellps` list (as read by
#'   `rgdal::projInfo("ellps")` in version 1.x), checked against EPSG where an
#'   EPSG entry exists. The build script is `data-raw/create_Ellipsoids.R`.
#' @examples
#' Ellipsoids[Ellipsoids$Ellipsoids == "WGS84", c("Ellipsoids", "a", "f")]
"Ellipsoids"

#' Value of one arc-second in radians.
#'
#' `Sin_1` = \eqn{\pi / (180 \times 3600)}, about \eqn{4.848 \times 10^{-6}}.
#' Kept for compatibility; the package no longer needs it internally.
#'
#' @format A numeric value.
#' @examples
#' Sin_1
"Sin_1"

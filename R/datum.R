#' Datum transformation with a Helmert (7-parameter) similarity transformation.
#'
#' Transforms geocentric Cartesian coordinates from one datum to another with
#' the position-vector form of the Bursa-Wolf (Helmert) transformation, EPSG
#' method 9606:
#' \deqn{\begin{pmatrix}X'\\Y'\\Z'\end{pmatrix} =
#'   \begin{pmatrix}dX\\dY\\dZ\end{pmatrix} +
#'   (1 + s) \begin{pmatrix}1 & -r_Z & r_Y\\ r_Z & 1 & -r_X\\ -r_Y & r_X & 1
#'   \end{pmatrix}
#'   \begin{pmatrix}X\\Y\\Z\end{pmatrix}}
#' with rotations in radians and the scale `s` in parts per million. The
#' parameters are those of the source-to-target transformation, and they must
#' come from an authoritative source (for example the EPSG registry or the
#' national mapping agency). This package does not store a parameter table.
#' Convert to geocentric coordinates with [cartesian()] and back with
#' [geodesic()] using the target ellipsoid.
#'
#' @param X,Y,Z Geocentric coordinates (metres) in the source datum.
#' @param dX,dY,dZ Translations (metres). DEFAULT: 0
#' @param rX,rY,rZ Rotations, arc-seconds. DEFAULT: 0
#' @param scale_ppm Scale change, parts per million. DEFAULT: 0
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A data frame with columns `X`, `Y`, `Z` in the target datum.
#' @export
#' @references EPSG Geodetic Parameter Dataset, Guidance Note 7-2 (OGP
#'   Publication 373-7-2): Position Vector transformation, EPSG method 9606.
#' @examples
#' # Zero parameters leave the coordinates unchanged.
#' helmert_transform(1711591.78, -5060304.17, -3473256.69)
#' # Translation of 10 m east and a 1 ppm scale change.
#' helmert_transform(1711591.78, -5060304.17, -3473256.69, dX = 10,
#'                   scale_ppm = 1)
helmert_transform <- function(X, Y, Z, dX = 0, dY = 0, dZ = 0,
                              rX = 0, rY = 0, rZ = 0, scale_ppm = 0,
                              digits = 4) {
  .check_digits(digits)
  v <- .recycle(X, Y, Z, dX, dY, dZ, rX, rY, rZ, scale_ppm)
  asec <- pi / (180 * 3600)
  rx <- v[[7]] * asec; ry <- v[[8]] * asec; rz <- v[[9]] * asec
  s <- v[[10]] * 1e-6
  x <- v[[1]]; y <- v[[2]]; z <- v[[3]]
  data.frame(
    X = round(v[[4]] + (1 + s) * (x - rz * y + ry * z), digits),
    Y = round(v[[5]] + (1 + s) * (rz * x + y - rx * z), digits),
    Z = round(v[[6]] + (1 + s) * (-ry * x + rx * y + z), digits)
  )
}

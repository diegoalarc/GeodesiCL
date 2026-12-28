#' Distance and azimuth between two points in plane coordinates.
#'
#' Plane (grid) inverse problem: distance and azimuth from point 1 to point 2,
#' where the azimuth is measured clockwise from grid north.
#'
#' @param x1,y1 Coordinates of the first point (East and North, metres).
#' @param x2,y2 Coordinates of the second point.
#' @param units Units of the azimuth: `"deg"` (sexagesimal degrees) or `"gon"`
#'   (centesimal degrees, used in some countries). DEFAULT: "deg"
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A data frame with columns `distance` (metres) and `azimuth`, in
#'   `[0, 360)` degrees or `[0, 400)` gon.
#' @seealso [forward_plane()]
#' @export
#' @examples
#' inverse_plane(374795.176, 6276277.669, 374501.324, 6275559.163)
inverse_plane <- function(x1, y1, x2, y2, units = c("deg", "gon"),
                          digits = 4) {
  .check_digits(digits)
  units <- match.arg(units)
  v <- .recycle(x1, y1, x2, y2)
  dx <- v[[3]] - v[[1]]
  dy <- v[[4]] - v[[2]]
  az <- .azimuth_norm(atan2(dx, dy))
  data.frame(
    distance = round(sqrt(dx^2 + dy^2), digits),
    azimuth = round(.rad_to_angle(az, units), digits)
  )
}

#' Coordinates from a bearing and distance in plane coordinates.
#'
#' Plane (grid) direct problem, the usual step of a traverse:
#' \eqn{E_2 = E_1 + D \sin\alpha}, \eqn{N_2 = N_1 + D \cos\alpha}.
#'
#' @param x,y Coordinates of the starting point (East and North, metres).
#' @param azimuth Azimuth measured clockwise from grid north.
#' @param distance Horizontal distance (grid), metres.
#' @param units Units of `azimuth`: `"deg"` or `"gon"`. DEFAULT: "deg"
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A data frame with columns `X` and `Y` (the new point).
#' @seealso [inverse_plane()]
#' @export
#' @examples
#' forward_plane(374795.176, 6276277.669, azimuth = 225.5, distance = 120.25)
forward_plane <- function(x, y, azimuth, distance, units = c("deg", "gon"),
                          digits = 4) {
  .check_digits(digits)
  units <- match.arg(units)
  v <- .recycle(x, y, azimuth, distance)
  az <- .angle_to_rad(v[[3]], units)
  data.frame(
    X = round(v[[1]] + v[[4]] * sin(az), digits),
    Y = round(v[[2]] + v[[4]] * cos(az), digits)
  )
}

#' Area of a polygon from plane coordinates.
#'
#' Area by the shoelace formula. The polygon is closed automatically; the
#' vertices must be given in order around the boundary (clockwise or
#' counter-clockwise). Self-intersecting polygons give meaningless areas.
#'
#' @param x,y Coordinates of the vertices (metres), in order.
#'
#' @return A data frame with `area_m2` (square metres) and `area_ha`
#'   (hectares).
#' @export
#' @examples
#' polygon_area(x = c(0, 100, 100, 0), y = c(0, 0, 50, 50))
polygon_area <- function(x, y) {
  x <- as.numeric(x)
  y <- as.numeric(y)
  if (length(x) != length(y)) stop("`x` and `y` must have the same length.",
                                   call. = FALSE)
  n <- length(x)
  if (n < 3L) stop("At least three vertices are needed.", call. = FALSE)
  nxt <- c(2:n, 1L)
  a2 <- sum(x * y[nxt] - x[nxt] * y)
  area <- abs(a2) / 2
  data.frame(area_m2 = area, area_ha = area / 10000)
}

# Internal helpers for reference-ellipsoid lookup -------------------------------

# Normalise a name for matching: "WGS-84", "wgs84" and "WGS 84" all become "WGS84".
.ellipsoid_key <- function(x) toupper(gsub("[^A-Za-z0-9]", "", x))

# Alternative names that refer to an ellipsoid already in the table.
.ellipsoid_aliases <- c(
  SIRGAS     = "GRS80",
  SIRGAS2000 = "GRS80",
  GRS1980    = "GRS80",
  WGS1984    = "WGS84"
)

# Resolve `ellipsoid` (a row number of `Ellipsoids`, or a name such as "WGS84")
# to a row index.
.ellipsoid_index <- function(ellipsoid) {
  n <- nrow(Ellipsoids)
  if (is.numeric(ellipsoid)) {
    if (length(ellipsoid) != 1L || is.na(ellipsoid) ||
        ellipsoid != round(ellipsoid) || ellipsoid < 1 || ellipsoid > n) {
      stop("A numeric `ellipsoid` must be a whole number from 1 to ", n,
           ". See ellipsoid_info().", call. = FALSE)
    }
    return(as.integer(ellipsoid))
  }
  if (!is.character(ellipsoid) || length(ellipsoid) != 1L || is.na(ellipsoid)) {
    stop("`ellipsoid` must be a row number or a name such as \"WGS84\". ",
         "See ellipsoid_info().", call. = FALSE)
  }
  key <- .ellipsoid_key(ellipsoid)
  if (key %in% names(.ellipsoid_aliases)) {
    key <- .ellipsoid_aliases[[key]]
  }
  i <- match(key, .ellipsoid_key(Ellipsoids$Ellipsoids))
  if (is.na(i)) {
    stop("Unknown ellipsoid \"", ellipsoid, "\". See ellipsoid_info().",
         call. = FALSE)
  }
  i
}

# Numeric parameters of one ellipsoid, as used by the internal formulas.
.ellipsoid_params <- function(ellipsoid) {
  row <- Ellipsoids[.ellipsoid_index(ellipsoid), , drop = FALSE]
  list(
    name        = row$Ellipsoids,
    description = row$Description,
    a           = row$a,
    b           = row$b,
    f           = row$f,
    e2          = row[["e^2"]],
    ep2         = row[["e'^2"]]
  )
}

#' Reference ellipsoids available in GeodesiCL
#'
#' Lists the ellipsoids stored in the package, or returns the parameters of one
#' of them. Ellipsoids can be selected by row number (as in the original
#' version of the package) or by name, e.g. `"WGS84"`, `"GRS80"`, `"PSAD56"`,
#' `"SAD69"`. Common aliases are accepted: `"SIRGAS"` and `"SIRGAS2000"` mean
#' `"GRS80"`, and `"WGS-84"` means `"WGS84"`. The PSAD56 entry uses the
#' International 1924 parameters.
#'
#' Flattening and eccentricities are computed from the semi-major axis `a` and
#' the inverse flattening `1/f` (or from `b` when the ellipsoid is defined that
#' way):
#' \deqn{f = (a - b)/a, \quad e^2 = 2f - f^2, \quad e'^2 = e^2 / (1 - e^2).}
#'
#' @param ellipsoid `NULL` (default, lists all ellipsoids), a row number of
#'   [Ellipsoids], or an ellipsoid name.
#'
#' @return If `ellipsoid` is `NULL`, a data frame with one row per ellipsoid
#'   (`row`, `name`, `description`, `a`, `inv_flattening`, `b`). Otherwise a
#'   one-row data frame with the same columns plus `e2` and `ep2`.
#' @export
#' @seealso [Ellipsoids]
#' @examples
#' ellipsoid_info()
#' ellipsoid_info("WGS84")
#' ellipsoid_info(5)
ellipsoid_info <- function(ellipsoid = NULL) {
  if (is.null(ellipsoid)) {
    return(data.frame(
      row = seq_len(nrow(Ellipsoids)),
      name = Ellipsoids$Ellipsoids,
      description = Ellipsoids$Description,
      a = Ellipsoids$a,
      inv_flattening = Ellipsoids[["1/f"]],
      b = Ellipsoids$b,
      stringsAsFactors = FALSE
    ))
  }
  i <- .ellipsoid_index(ellipsoid)
  data.frame(
    row = i,
    name = Ellipsoids$Ellipsoids[i],
    description = Ellipsoids$Description[i],
    a = Ellipsoids$a[i],
    inv_flattening = Ellipsoids[["1/f"]][i],
    b = Ellipsoids$b[i],
    e2 = Ellipsoids[["e^2"]][i],
    ep2 = Ellipsoids[["e'^2"]][i],
    stringsAsFactors = FALSE
  )
}

#' To calculate 1 - e^2.
#'
#' Returns \eqn{1 - e^2} for the chosen ellipsoid.
#'
#' @param x Ellipsoid: row number of [Ellipsoids] or a name such as `"GRS80"`.
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A numeric value.
#' @export
#' @examples
#' E2(5)
#' E2("WGS84", digits = 10)
E2 <- function(x, digits = 4) {
  p <- .ellipsoid_params(x)
  round(1 - p$e2, digits)
}

#' To calculate 1 - e^2 sin^2(lat).
#'
#' Returns \eqn{1 - e^2 \sin^2\varphi}, the quantity under the square root in
#' the prime-vertical radius \eqn{N} and the meridian radius \eqn{M}.
#'
#' @param x Ellipsoid: row number of [Ellipsoids] or a name.
#' @param y Latitude in radians (vectorised).
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A numeric vector.
#' @export
#' @examples
#' E3(5, radians(-33, 38, 30.123456))
E3 <- function(x, y, digits = 4) {
  p <- .ellipsoid_params(x)
  round(1 - p$e2 * sin(y)^2, digits)
}

#' To calculate the radius of meridian curvature M.
#'
#' \eqn{M = a(1 - e^2) / (1 - e^2 \sin^2\varphi)^{3/2}}.
#'
#' @param x Ellipsoid: row number of [Ellipsoids] or a name.
#' @param y Latitude in radians (vectorised).
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A numeric vector, in metres.
#' @export
#' @references Snyder, J. P. (1987). Map Projections: A Working Manual. USGS
#'   Professional Paper 1395.
#' @examples
#' M(5, radians(-33, 38, 30.123456))
M <- function(x, y, digits = 4) {
  p <- .ellipsoid_params(x)
  round(p$a * (1 - p$e2) / (1 - p$e2 * sin(y)^2)^(3 / 2), digits)
}

#' To calculate the radius of the prime vertical N.
#'
#' \eqn{N = a / \sqrt{1 - e^2 \sin^2\varphi}}.
#'
#' @param x Ellipsoid: row number of [Ellipsoids] or a name.
#' @param y Latitude in radians (vectorised).
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A numeric vector, in metres.
#' @export
#' @references Snyder, J. P. (1987). Map Projections: A Working Manual. USGS
#'   Professional Paper 1395.
#' @examples
#' N(5, radians(-33, 38, 30.123456))
N <- function(x, y, digits = 4) {
  p <- .ellipsoid_params(x)
  round(p$a / sqrt(1 - p$e2 * sin(y)^2), digits)
}

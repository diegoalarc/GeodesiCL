# Internal: degrees, minutes, seconds -> decimal degrees (unrounded).
# The sign is taken from the first non-zero component, and minutes and seconds
# always carry the sign of the whole angle (e.g. -33 38 30 is -33.6417 degrees).
.dms_to_dd <- function(x, y, z) {
  v <- .recycle(x, y, z)
  x <- v[[1]]; y <- v[[2]]; z <- v[[3]]
  sgn <- ifelse(x != 0, sign(x), ifelse(y != 0, sign(y), sign(z)))
  sgn * (abs(x) + abs(y) / 60 + abs(z) / 3600)
}

#' To convert separated data in Degrees Minutes and Seconds to Decimal degrees.
#'
#' Converts an angle given as degrees, minutes and seconds into decimal
#' degrees. Negative values denote south latitudes and west longitudes.
#' The sign applies to the whole angle, so `sexagesimal(-33, 38, 30.12)`
#' returns `-33.6417`, not `-32.36`.
#'
#' Pass the sign on the first non-zero component only. Minutes and seconds are
#' always unsigned magnitudes.
#'
#' @param x Degrees (may be negative).
#' @param y Minutes (0 to 60). DEFAULT: 0
#' @param z Seconds (0 to 60). DEFAULT: 0
#' @param digits Number of digits to [round()] to. DEFAULT: 4
#'
#' @return A numeric vector of decimal degrees.
#' @export
#' @note In the first release (1.0.1) the minutes and seconds were added to a
#'   negative degree value and so came out with the wrong sign; see NEWS.md.
#' @details Sign convention: a negative value denotes a south latitude or a
#'   west longitude, as in ISO 6709 usage. For a degrees-minutes-seconds input
#'   the sign of the first non-zero component is applied to the whole angle.
#' @examples
#' sexagesimal(-33, 38, 30.123456)
#' sexagesimal(-71, 18, 44.86475, digits = 8)
sexagesimal <- function(x, y = 0, z = 0, digits = 4) {
  .check_digits(digits)
  round(.dms_to_dd(x, y, z), digits)
}

#' To convert decimal degrees into Degrees, Minutes and Seconds.
#'
#' The inverse of [sexagesimal()]. Returns the sign separately, so that
#' `sign * (degrees + minutes/60 + seconds/3600)` gives back the input.
#'
#' @param dd Decimal degrees (may be negative).
#' @param digits Number of decimal digits kept in the seconds. DEFAULT: 4
#'
#' @return A data frame with columns `sign` (-1 or 1), `degrees`, `minutes`
#'   and `seconds`, all unsigned except `sign`.
#' @export
#' @examples
#' dd_to_dms(-33.6417)
#' dd_to_dms(c(-71.312457, 10.5))
dd_to_dms <- function(dd, digits = 4) {
  .check_digits(digits)
  dd <- as.numeric(dd)
  sgn <- ifelse(dd < 0, -1, 1)
  a <- abs(dd)
  deg <- floor(a)
  min_f <- (a - deg) * 60
  min <- floor(min_f)
  sec <- round((min_f - min) * 60, digits)
  # Rounding can produce 60 seconds or 60 minutes: carry them up.
  carry_m <- !is.na(sec) & sec >= 60
  min[carry_m] <- min[carry_m] + 1
  sec[carry_m] <- sec[carry_m] - 60
  carry_d <- !is.na(min) & min >= 60
  deg[carry_d] <- deg[carry_d] + 1
  min[carry_d] <- min[carry_d] - 60
  data.frame(sign = sgn, degrees = deg, minutes = min, seconds = sec)
}

#' To convert separated data in Degrees Minutes and Seconds to Radians.
#'
#' Converts degrees, minutes and seconds to radians, using the same sign rule
#' as [sexagesimal()].
#'
#' @param x Value of Degree in Latitude or Longitude.
#' @param y Value of Minute in Latitude or Longitude.
#' @param z Value of Seconds in Latitude or Longitude.
#' @param digits Number of digits to [round()] to. DEFAULT: 4 (see the note).
#'
#' @return A numeric vector, in radians.
#' @note The default of `digits = 4` is kept from the original release for
#'   compatibility. It limits the result to about 20 arc-seconds, so use
#'   `digits = 10` or higher for survey work.
#' @export
#' @examples
#' radians(-33, 38, 30.123456)
#' radians(-33, 38, 30.123456, digits = 10)
radians <- function(x, y = 0, z = 0, digits = 4) {
  .check_digits(digits)
  round(.dms_to_dd(x, y, z) * pi / 180, digits)
}

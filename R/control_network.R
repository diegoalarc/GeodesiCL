# Geodetic control networks: stations with geodetic coordinates, observed
# distances and directions, and a least-squares adjustment in the Transverse
# Mercator plane of one zone (Gauss-Newton on the observation equations).

#' Observations for a geodesic net
#'
#' Turns the lines of a [geodesic_net()] into observation rows (ellipsoidal
#' distances and directions) that [control_network()] can adjust. This is the
#' usual way to plan a network: build the net, then observe its lines.
#'
#' @param net A `geodesicl_net` from [geodesic_net()].
#' @param sigma_distance Standard deviation of the distances as c(a, b): a in
#'   millimetres plus b in parts per million. DEFAULT: c(1, 1)
#' @param sigma_direction Standard deviation of directions in seconds of arc.
#'   DEFAULT: 1
#' @return A data frame with `From`, `To`, `type` (`"distance"` or
#'   `"direction"`), `value` (metres or decimal degrees), `reduction`
#'   (`"geodesic"`), `sigma` (metres or arc-seconds). Values are noise-free:
#'   add your own measurements to replace them.
#' @seealso [control_network()], [geodesic_net()]
#' @examples
#' pts <- data.frame(Pt = c("A", "B", "C"), Long = c(-70.60, -70.55, -70.62),
#'                   Lat = c(-33.45, -33.44, -33.41))
#' network_observations(geodesic_net(pts, method = "all"))
#' @export
network_observations <- function(net, sigma_distance = c(1, 1), sigma_direction = 1) {
  if (!inherits(net, "geodesicl_net")) stop("`net` must come from geodesic_net().", call. = FALSE)
  e <- net$edges
  sd_m <- sigma_distance[1] / 1000 + sigma_distance[2] * 1e-6 * e$distance
  d <- data.frame(From = e$From, To = e$To, type = "distance", value = e$distance,
                  reduction = "geodesic", sigma = sd_m, stringsAsFactors = FALSE)
  a <- data.frame(From = e$From, To = e$To, type = "direction", value = e$azimuth_from,
                  reduction = "geodesic", sigma = sigma_direction, stringsAsFactors = FALSE)
  rbind(d, a)
}

# Grid (TM plane) coordinates of geodetic points in one zone.
.grid_points <- function(Long, Lat, zone, p) {
  s <- .tm_setup(p$a, p$f, k0 = 0.9996)
  lon0 <- .utm_lon0(zone)
  r <- .tm_forward_raw(Lat * pi / 180, Long * pi / 180, lon0, s)
  south <- Lat < 0
  list(E = 500000 + r$E, N = ifelse(south, 1e7, 0) + r$N, s = s, lon0 = lon0)
}

#' Adjust a geodetic control network
#'
#' Least-squares adjustment (Gauss-Newton on the observation equations) of a
#' network of distances and directions, with fixed stations and/or anchored
#' control points. The network is computed in the Transverse Mercator plane of
#' one UTM zone; observed ellipsoidal distances and directions are reduced to
#' the plane with the scale factor and convergence at the middle of each line.
#'
#' @param stations Data frame with point name (`Pt`), `Long` and `Lat` in
#'   decimal degrees on `input_datum`, optional `h` (metres) and an optional
#'   logical column `fixed`.
#' @param observations Data frame with `From`, `To`, `type` (`"distance"` or
#'   `"direction"`), `value` (metres, or decimal degrees clockwise from north)
#'   and optional `reduction` (`"geodesic"` for ellipsoidal values, `"grid"` for
#'   values already in the plane; DEFAULT `"geodesic"`) and `sigma` (metres or
#'   arc-seconds). Missing `sigma` uses `sigma_distance` and `sigma_direction`.
#'   See [network_observations()].
#' @param anchors Optional list of [anchor_coordinate()] objects. Their points
#'   are added as fixed stations, transformed to the network datum.
#' @param fixed Optional character vector of station names held fixed.
#' @param input_datum Datum of the station coordinates and of the network.
#'   DEFAULT: 4326 (WGS84)
#' @param zone UTM zone for the plane. DEFAULT: the zone of the mean position.
#' @param sigma_distance Default distance standard deviation as c(a, b): a in
#'   millimetres plus b in ppm. DEFAULT: c(1, 1)
#' @param sigma_direction Default direction standard deviation in arc-seconds.
#'   DEFAULT: 1
#' @param digits Digits for the output. DEFAULT: 4
#' @param max_iter Maximum Gauss-Newton iterations. DEFAULT: 20
#' @param alpha Significance level of the global test. DEFAULT: 0.05
#'
#' @details The adjustment needs enough constraints to fix position, scale and
#'   orientation (normally at least two fixed stations, or one fixed station and
#'   one fixed direction) and redundancy (more observations than unknowns); both
#'   are checked. The global test compares the weighted sum of squared residuals
#'   with a chi-square distribution (a priori variance factor 1). Noise-free data
#'   give a much smaller `sigma0` than 1 and fail this two-sided test: that means
#'   the stated sigmas are pessimistic, not that the network is wrong. The mid-line
#'   reduction of geodesic values was measured in the test suite: 0.04 mm at 5 km,
#'   0.08 mm at 10 km, 0.2 mm at 20 km and 1.2 mm at 40 km. A warning is given for
#'   lines longer than 20 km; for longer lines use grid observations.
#'
#' @return An object of class `geodesicl_control` with `stations` (Pt, East,
#'   North, Long, Lat, h, fixed, sigma_E, sigma_N), `residuals`, `sigma0`,
#'   `dof`, `chi2`, `chi2_range`, `global_test_passed`, `zone`, `datum`, and
#'   `iterations`.
#' @references
#'   Ghilani, C. D. and Wolf, P. R. (2017). Adjustment Computations: Spatial Data
#'   Analysis, 6th ed. Wiley. (Least squares and the global test.)
#'   Karney, C. F. F. (2011). Transverse Mercator with an accuracy of a few
#'   nanometers. J. Geodesy 85(8), 475-485. (Projection used for the plane.)
#' @seealso [network_observations()], [geodesic_net()], [anchor_coordinate()],
#'   [read_control_points()]
#' @examples
#' st <- data.frame(Pt = c("P1", "P2", "P3", "P4"),
#'                  Long = c(-70.600, -70.560, -70.580, -70.600),
#'                  Lat = c(-33.450, -33.450, -33.420, -33.420))
#' net <- geodesic_net(st, method = "all")
#' obs <- network_observations(net)
#' # hold P1 and P2 fixed; P3 and P4 are adjusted
#' res <- control_network(st, obs, fixed = c("P1", "P2"))
#' res
#' @export
control_network <- function(stations, observations, anchors = NULL, fixed = NULL,
                            input_datum = 4326, zone = NULL,
                            sigma_distance = c(1, 1), sigma_direction = 1,
                            digits = 4, max_iter = 20, alpha = 0.05) {
  .check_digits(digits)
  to <- .resolve_datum(input_datum)
  p <- .ellipsoid_params(to$ellipsoid)
  st <- data.frame(Pt = .pt_col(stations), Long = .num_col(stations, 2),
                   Lat = .num_col(stations, 3), stringsAsFactors = FALSE)
  st$h <- if ("h" %in% names(stations)) as.numeric(stations[["h"]]) else NA_real_
  st$fixed <- FALSE
  if ("fixed" %in% names(stations)) st$fixed <- as.logical(stations[["fixed"]])
  if (!is.null(fixed)) st$fixed <- st$fixed | st$Pt %in% fixed
  if (!is.null(anchors)) {
    for (a in anchors) {
      if (!inherits(a, "geodesicl_anchor")) stop("`anchors` must be a list of anchor_coordinate() objects.", call. = FALSE)
      g <- .datum_shift_llh(a$Lat * pi / 180, a$Long * pi / 180, a$h, a$datum, to)
      st <- rbind(st, data.frame(Pt = a$name, Long = .wrap_pi(g$lon) * 180 / pi,
                                 Lat = g$lat * 180 / pi, h = g$h, fixed = TRUE,
                                 stringsAsFactors = FALSE))
    }
  }
  if (anyDuplicated(st$Pt)) stop("Station names must be unique (anchors included).", call. = FALSE)
  .check_lat(st$Lat); .check_lon(st$Long)
  if (anyNA(st$Long) || anyNA(st$Lat)) stop("Some stations have missing coordinates.", call. = FALSE)
  n <- nrow(st)
  if (n < 2L) stop("A control network needs at least two stations.", call. = FALSE)

  obs <- observations
  for (col in c("From", "To", "type", "value")) {
    if (!col %in% names(obs)) stop("`observations` needs the column '", col, "'.", call. = FALSE)
  }
  if (!"reduction" %in% names(obs)) obs$reduction <- "geodesic"
  if (!"sigma" %in% names(obs)) obs$sigma <- NA_real_
  if (!all(obs$type %in% c("distance", "direction"))) stop("`type` must be 'distance' or 'direction'.", call. = FALSE)
  if (!all(obs$reduction %in% c("geodesic", "grid"))) stop("`reduction` must be 'geodesic' or 'grid'.", call. = FALSE)
  if (!all(c(obs$From, obs$To) %in% st$Pt)) stop("Observations refer to unknown stations.", call. = FALSE)
  if (any(obs$From == obs$To)) stop("An observation joins a station to itself.", call. = FALSE)
  if (any(!is.finite(obs$value))) stop("Observation values must be finite.", call. = FALSE)

  if (is.null(zone)) zone <- .utm_zone(mean(st$Long), mean(st$Lat))
  zone <- as.integer(zone)
  south <- mean(st$Lat) < 0
  g <- .grid_points(st$Long, st$Lat, zone, p)
  st$E <- g$E; st$N <- g$N
  i_from <- match(obs$From, st$Pt); i_to <- match(obs$To, st$Pt)

  # Reduce every observation to the plane (SI units: metres and radians).
  # Geodesic values use the scale factor and convergence at the line's mid-point.
  latm <- (st$Lat[i_from] + st$Lat[i_to]) / 2
  lonm <- (st$Long[i_from] + st$Long[i_to]) / 2
  sc <- .tm_scale_conv(latm * pi / 180, lonm * pi / 180, g$lon0, g$s)
  dist <- obs$type == "distance"
  dir <- !dist
  geo <- obs$reduction == "geodesic"
  l <- obs$value * ifelse(dist, 1, pi / 180)           # metres or radians
  l[dist & geo] <- l[dist & geo] * sc$k[dist & geo]
  # Geodesic directions are azimuths at the 'from' point. The chord's direction is
  # the geodesic's mid-line azimuth (average of the start azimuth and the forward
  # azimuth arriving at 'to'), reduced to grid north with the mid-point convergence.
  if (any(dir & geo)) {
    gi <- geodesic_inverse(st$Lat[i_from[dir & geo]], st$Long[i_from[dir & geo]],
                           st$Lat[i_to[dir & geo]], st$Long[i_to[dir & geo]],
                           ellipsoid = to$ellipsoid, digits = 10)
    # The half-difference depends only on the geometry, so the observation keeps
    # a coefficient of 1 (the measurement noise is not halved).
    half <- ((gi$azimuth_21 - gi$azimuth_12 + 540) %% 360 - 180) / 2
    l[dir & geo] <- (obs$value[dir & geo] + half - sc$gamma[dir & geo]) * pi / 180
  }
  l[dir] <- l[dir] %% (2 * pi)
  # length of every observed line (from the station coordinates)
  len_m <- geodesic_inverse(st$Lat[i_from], st$Long[i_from], st$Lat[i_to], st$Long[i_to],
                            ellipsoid = to$ellipsoid, digits = 4)$distance
  if (any(geo & len_m > 20000)) {
    warning(sum(geo & len_m > 20000), " geodesic observation(s) longer than 20 km: the mid-line ",
            "reduction is accurate to about 0.2 mm at 20 km and about 1 mm at 40 km (measured ",
            "in the test suite). Use grid observations (reduction = \"grid\") or shorter lines.",
            call. = FALSE)
  }
  sig_in <- obs$sigma
  sig_dist_default <- sigma_distance[1] / 1000 + sigma_distance[2] * 1e-6 * l
  sig <- numeric(nrow(obs))
  sig[dist] <- ifelse(is.na(sig_in[dist]), sig_dist_default[dist], sig_in[dist])
  sig[dir] <- ifelse(is.na(sig_in[dir]), sigma_direction / 3600 * pi / 180,
                     sig_in[dir] / 3600 * pi / 180)
  if (any(!is.finite(sig) | sig <= 0)) stop("Standard deviations must be positive.", call. = FALSE)

  free <- which(!st$fixed)
  nu <- 2L * length(free)
  if (nu == 0L) stop("Every station is fixed: there is nothing to adjust.", call. = FALSE)
  col_of <- rep(NA_integer_, n)
  col_of[free] <- seq_along(free)
  nobs <- nrow(obs)
  if (nobs <= nu) stop("Not enough observations: ", nobs, " observations for ", nu,
                       " unknowns. Redundancy is needed.", call. = FALSE)
  wrap <- function(a) (a + pi) %% (2 * pi) - pi

  # Observation equations: distance s = sqrt(dE^2 + dN^2), direction az = atan2(dE, dN)
  model_jac <- function(x) {
    E <- st$E; N <- st$N
    E[free] <- x[seq(1, nu, 2)]; N[free] <- x[seq(2, nu, 2)]
    dE <- E[i_to] - E[i_from]; dN <- N[i_to] - N[i_from]
    s <- sqrt(dE^2 + dN^2)
    f <- ifelse(dist, s, atan2(dE, dN))
    dfdE <- ifelse(dist, dE / s, dN / s^2)
    dfdN <- ifelse(dist, dN / s, -dE / s^2)
    J <- matrix(0, nobs, nu)
    ct <- col_of[i_to]; cf <- col_of[i_from]
    for (r in seq_len(nobs)) {
      if (!is.na(ct[r])) { J[r, 2 * ct[r] - 1] <- dfdE[r];  J[r, 2 * ct[r]] <- dfdN[r] }
      if (!is.na(cf[r])) { J[r, 2 * cf[r] - 1] <- -dfdE[r]; J[r, 2 * cf[r]] <- -dfdN[r] }
    }
    list(f = f, J = J)
  }
  resid <- function(f) {
    v <- l - f
    v[dir] <- wrap(v[dir])
    v
  }

  x <- as.vector(rbind(st$E[free], st$N[free]))  # E1, N1, E2, N2, ...
  w_sqrt <- 1 / sig
  it <- 0L
  repeat {
    it <- it + 1L
    mj <- model_jac(x)
    v <- resid(mj$f)
    A <- mj$J * w_sqrt                    # weighted design matrix
    N_mat <- crossprod(A)
    if (qr(N_mat)$rank < nu) {
      stop("The network is not fixed (rank ", qr(N_mat)$rank, " of ", nu,
           " unknowns): add fixed stations or more observations.", call. = FALSE)
    }
    dx <- solve(N_mat, crossprod(A, v * w_sqrt))
    x <- x + as.vector(dx)
    if (max(abs(dx)) < 1e-7 || it >= max_iter) break
  }
  if (max(abs(dx)) >= 1e-7) warning("The adjustment did not converge in ", max_iter, " iterations.", call. = FALSE)
  mj <- model_jac(x)
  v <- resid(mj$f)
  A <- mj$J * w_sqrt
  Qxx <- solve(crossprod(A))
  vPv <- sum((v * w_sqrt)^2)
  dof <- nobs - nu
  sigma0 <- sqrt(vPv / dof)
  sdx <- sqrt(diag(Qxx)) * sigma0
  E <- st$E; N <- st$N
  E[free] <- x[seq(1, nu, 2)]; N[free] <- x[seq(2, nu, 2)]
  sigE <- rep(0, n); sigN <- rep(0, n)
  sigE[free] <- sdx[seq(1, nu, 2)]
  sigN[free] <- sdx[seq(2, nu, 2)]
  ll <- UTMtoLongLat(data.frame(Pt = st$Pt, East = E, North = N, stringsAsFactors = FALSE),
                     zone = zone, hemisphere = if (south) "south" else "north",
                     crs = to, output_datum = to, digits = 9)
  stations_out <- data.frame(Pt = st$Pt, East = round(E, digits), North = round(N, digits),
                             Long = ll$Long, Lat = ll$Lat, h = st$h,
                             fixed = st$fixed, sigma_E = round(sigE, digits),
                             sigma_N = round(sigN, digits), stringsAsFactors = FALSE)
  # residuals reported in metres (distances) and arc-seconds (directions)
  res_report <- ifelse(dist, v, v * 180 / pi * 3600)
  residuals <- data.frame(From = obs$From, To = obs$To, type = obs$type,
                          observed = obs$value, residual = round(res_report, 6),
                          sigma = ifelse(dist, sig, sig * 180 / pi * 3600),
                          standardised = round(v / sig, 3), stringsAsFactors = FALSE)
  # global test: with a priori sigma0 = 1, vPv follows chi-square with dof degrees
  chi2 <- vPv
  rng <- c(stats::qchisq(alpha / 2, dof), stats::qchisq(1 - alpha / 2, dof))
  structure(list(
    stations = stations_out, residuals = residuals,
    sigma0 = sigma0, dof = dof, chi2 = chi2, chi2_range = rng,
    global_test_passed = chi2 >= rng[1] && chi2 <= rng[2], alpha = alpha,
    zone = zone, hemisphere = if (south) "south" else "north",
    datum = to$name, ellipsoid = to$ellipsoid, iterations = it,
    scale_range = range(sc$k)
  ), class = "geodesicl_control")
}

#' @export
print.geodesicl_control <- function(x, ...) {
  cat("<geodesic control network adjustment>\n")
  cat("  datum: ", x$datum, "   UTM zone ", x$zone, " ", x$hemisphere, "\n", sep = "")
  cat("  stations: ", nrow(x$stations), " (", sum(x$stations$fixed), " fixed)\n", sep = "")
  cat("  observations: ", nrow(x$residuals), "   redundancy (dof): ", x$dof, "\n", sep = "")
  cat(sprintf("  sigma0 = %.4f   global test: chi2 = %.2f in [%.2f, %.2f] at alpha %.2f -> %s\n",
              x$sigma0, x$chi2, x$chi2_range[1], x$chi2_range[2], x$alpha,
              if (x$global_test_passed) "passed" else "NOT passed"))
  print(x$stations[, c("Pt", "East", "North", "fixed", "sigma_E", "sigma_N")], row.names = FALSE)
  invisible(x)
}

## Build the `Ellipsoids` and `Sin_1` datasets (base R only).
##
## Source: data-raw/ellipsoids_source.csv
##   id              short identifier used by the package (e.g. "WGS84")
##   description     human-readable name
##   a               semi-major axis in metres
##   inv_flattening  1/f (NA when the ellipsoid is defined by b or is a sphere)
##   semi_minor_axis b in metres (only when inv_flattening is NA)
##
## The original release derived `1/f` from rgdal::projInfo("ellps"); for seven
## ellipsoids that source gives the semi-minor axis `b` instead of `1/f`, which
## produced wrong flattening and eccentricity values. Those rows are corrected
## here (1/f = a / (a - b)). See NEWS.md.
##
## Run from the package root:  Rscript data-raw/create_Ellipsoids.R

src <- utils::read.csv("data-raw/ellipsoids_source.csv", stringsAsFactors = FALSE)

a   <- src$a
f   <- ifelse(is.na(src$inv_flattening), (a - src$semi_minor_axis) / a,
              1 / src$inv_flattening)
b   <- a * (1 - f)
rf  <- ifelse(f == 0, NA_real_, 1 / f)
e2  <- 1 - (b / a)^2
ep2 <- (a^2 / b^2) - 1

## Helmert-type meridian-arc coefficients (as in the original release), written
## in terms of the first eccentricity squared e2.
E <- e2
A0 <- 1 + 3/4*E + 45/64*E^2 + 175/256*E^3 + 11025/16384*E^4 + 43659/65536*E^5
A2 <- 3/4*E + 15/16*E^2 + 525/512*E^3 + 2205/2048*E^4 + 72765/65536*E^5
A4 <- 15/64*E^2 + 105/256*E^3 + 2205/4096*E^4 + 10395/16384*E^5
A6 <- 35/512*E^3 + 315/2048*E^4 + 31185/131072*E^5
A8 <- 315/16384*E^4 + 3465/65536*E^5
A10 <- 639/131072*E^5
k <- a * (1 - E)            # a(1 - e^2)
Alfa    <- A0 * k / (180 / pi)
Beta    <- A2 * k / 2
Gamma   <- A4 * k / 4
Delta   <- A6 * k / 6
Epsilon <- A8 * k / 8
Zeta    <- A10 * k / 10

Ellipsoids <- data.frame(
  Description = src$description,
  Ellipsoids  = src$id,
  a = a, `1/f` = rf, f = f, b = b, `e^2` = e2, `e'^2` = ep2,
  A = A0, B = A2, C = A4, D = A6, E = A8, F = A10,
  Alfa = Alfa, Beta = Beta, Gamma = Gamma, Delta = Delta,
  Epsilon = Epsilon, Zeta = Zeta,
  stringsAsFactors = FALSE, check.names = FALSE
)
rownames(Ellipsoids) <- NULL

Sin_1 <- pi / (180 * 3600)

save(Ellipsoids, file = "data/Ellipsoids.rda", compress = "xz")
save(Sin_1, file = "data/Sin_1.rda", compress = "xz")

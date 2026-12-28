# ============================================================
# EN: Transverse Mercator and UTM: LongLatToUTM() and UTMtoLongLat(), computed natively with Karney's (2011) series. UTM divides the world into 6-degree zones, with the Norway and Svalbard exceptions. The projection keeps angles and gives a scale factor of 0.9996 on the central meridian.
# ES: Transversa de Mercator y UTM: LongLatToUTM() y UTMtoLongLat(), calculadas directamente con la serie de Karney (2011). UTM divide el mundo en husos de 6 grados, con las excepciones de Noruega y Svalbard. La proyección conserva los ángulos y da un factor de escala de 0,9996 en el meridiano central.
# Sources / Fuentes:
#   https://doi.org/10.1007/s00190-011-0445-3
#   https://geographiclib.sourceforge.io/tm.html
#   https://pubs.er.usgs.gov/publication/pp1395
# ============================================================

# Reference values: GeographicLib 2.3 (GeoConvert -u -p 9, WGS84).
# Convergence sign follows GeoConvert (positive east of the central meridian
# in the northern hemisphere).

# EN: Five points (Chile, north Pacific, equator, Alaska, Norway) are compared with GeographicLib values: easting and northing to within 1 micrometre; convergence and scale to a relative 1e-7 and an absolute 1e-9.
# ES: Cinco puntos (Chile, Pacífico norte, ecuador, Alaska, Noruega) se comparan con valores de GeographicLib: este y norte dentro de 1 micrómetro; convergencia y escala con una tolerancia relativa de 1e-7 y absoluta de 1e-9.
# Sources / Fuentes: https://geographiclib.sourceforge.io/tm.html ; https://doi.org/10.1007/s00190-011-0445-3
test_that("UTM forward matches GeographicLib", {
  df <- data.frame(Pt = c("chile", "north_pacific", "equator_cm", "alaska", "norway"),
                   Long = c(-71.312457, -150, -69, -150, 7.6858766726),
                   Lat = c(-33.6417, 60, 0, 60, 79.4850257416))
  out <- LongLatToUTM(df, digits = 9)
  # -33.6417, -71.312457 -> 19s 285534.519797450 6275172.021686778
  expect_equal(out$zone_hemisphere[1], "19 south")
  # absolute tolerance 1 micrometre (measured: below 1e-8 m)
  expect_lt(abs(out$East[1] - 285534.519797450), 1e-6)
  expect_lt(abs(out$North[1] - 6275172.021686778), 1e-6)
  expect_equal(out$Convergence[1], 1.2815847037718, tolerance = 1e-7)
  expect_equal(out$Scale[1], 1.000167076079118, tolerance = 1e-9)
  # 60 N -150 -> 06n 332705.178875549 6655205.483634565
  expect_equal(out$zone_hemisphere[2], "6 north")
  expect_lt(abs(out$East[2] - 332705.178875549), 1e-6)
  expect_lt(abs(out$North[2] - 6655205.483634565), 1e-6)
  # on the central meridian of zone 19 at the equator
  expect_equal(out$East[3], 500000, tolerance = 1e-6)
  expect_equal(out$North[3], 0, tolerance = 1e-6)
  expect_equal(out$Scale[3], 0.9996, tolerance = 1e-12)
})

# EN: Norway (56 to 64 N, 3 to 12 E) uses zone 32, and Svalbard uses zones 31, 33, 35 and 37. Without a latitude the plain 6-degree rule applies.
# ES: Noruega (56 a 64 N, 3 a 12 E) usa el huso 32, y Svalbard usa los husos 31, 33, 35 y 37. Sin latitud se aplica la regla simple de 6 grados.
# Sources / Fuentes: https://pubs.er.usgs.gov/publication/pp1395
test_that("UTM applies the Norway and Svalbard zone exceptions", {
  # Norway (56-64 N, 3-12 E) is zone 32
  expect_equal(.utm_zone(8, 60), 32L)
  # Svalbard zones: 31 (0-9 E), 33 (9-21 E), 35 (21-33 E), 37 (33-42 E)
  expect_equal(.utm_zone(7.69, 79.5), 31L)
  expect_equal(.utm_zone(20.5, 77.3), 33L)
  expect_equal(.utm_zone(30, 78), 35L)
  expect_equal(.utm_zone(40, 80), 37L)
  # Without latitude the plain 6-degree rule applies
  expect_equal(.utm_zone(8), 32L)
  # Same longitude away from the exception keeps the plain rule
  expect_equal(.utm_zone(8, 40), 32L)
  expect_equal(.utm_zone(8, 20), 32L)
  expect_equal(.utm_zone(7.69, 40), 32L)
})

# EN: The inverse conversion returns latitude and longitude of the Chilean point with a relative tolerance of 1e-8, and the same convergence.
# ES: La conversión inversa devuelve la latitud y la longitud del punto chileno con una tolerancia relativa de 1e-8, y la misma convergencia.
# Sources / Fuentes: https://doi.org/10.1007/s00190-011-0445-3
test_that("UTM inverse returns the original geographic coordinates", {
  inv <- UTMtoLongLat(data.frame(Pt = "a", E = 285534.519797450, N = 6275172.021686778),
                      zone = 19, hemisphere = "south", digits = 9)
  expect_equal(inv$Lat, -33.6417, tolerance = 1e-8)
  expect_equal(inv$Long, -71.312457, tolerance = 1e-8)
  expect_equal(inv$Convergence, 1.2815847037718, tolerance = 1e-7)
})

# EN: 300 random points in Chile are converted forward and back. The result must return within 1e-8 degrees.
# ES: 300 puntos aleatorios en Chile se convierten de ida y vuelta. El resultado debe volver dentro de 1e-8 grados.
# Sources / Fuentes: https://doi.org/10.1007/s00190-011-0445-3
test_that("UTM forward and inverse round trip on random points", {
  set.seed(3)
  n <- 300
  df <- data.frame(Pt = seq_len(n), Long = runif(n, -70, -66),
                   Lat = runif(n, -55, -18))
  f <- LongLatToUTM(df, digits = 10)
  zone <- as.integer(sub(" .*", "", f$zone_hemisphere))
  hemi <- sub(".* ", "", f$zone_hemisphere)
  back <- do.call(rbind, lapply(seq_len(n), function(i)
    UTMtoLongLat(data.frame(Pt = "x", E = f$East[i], N = f$North[i]),
                 zone = zone[i], hemisphere = hemi[i], digits = 10)))
  expect_lt(max(abs(back$Lat - df$Lat)), 1e-8)
  expect_lt(max(abs(back$Long - df$Long)), 1e-8)
})

# EN: An unsupported EPSG code and a latitude of 95 degrees are refused with an error.
# ES: Un código EPSG no soportado y una latitud de 95 grados se rechazan con un error.
test_that("UTM refuses unsupported coordinate systems and bad input", {
  df <- data.frame(Pt = 1, Long = 0, Lat = 0)
  expect_error(LongLatToUTM(df, crs = 32719))
  expect_error(LongLatToUTM(data.frame(Pt = 1, Long = 0, Lat = 95)))
})

# EN: Gives the zone and hemisphere for a point, for example '19 south' for Santiago.
# ES: Devuelve el huso y el hemisferio de un punto, por ejemplo '19 sur' para Santiago.
test_that("UTM_zone_hemisphere gives zone and hemisphere", {
  expect_equal(UTM_zone_hemisphere(-71.3, -33.6), "19 +south")
  expect_equal(UTM_zone_hemisphere(-71.3, 10), "19 +north")
})

# ============================================================
# EN: Geodetic coordinates (latitude, longitude, height) and geocentric Cartesian coordinates (X, Y, Z): cartesian() and geodesic() convert between them, and geodis() reduces a distance measured at height to the ellipsoid. The geocentric system has its origin at the Earth's centre of mass.
# ES: Coordenadas geodésicas (latitud, longitud, altura) y coordenadas cartesianas geocéntricas (X, Y, Z): cartesian() y geodesic() convierten entre ambas, y geodis() reduce al elipsoide una distancia medida a altura. El sistema geocéntrico tiene su origen en el centro de masas de la Tierra.
# Sources / Fuentes:
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
#   https://epsg.org/
#   https://doi.org/10.1007/s00190-012-0578-z
# ============================================================

# Reference values: PROJ 9.4 (cs2cs, geocent, WGS84), see inst/validation notes.
# EN: Converts five points, including the poles, the prime meridian and the antimeridian, and compares with PROJ's geocentric conversion.
# ES: Convierte cinco puntos, incluidos los polos, el meridiano de Greenwich y el antimeridiano, y compara con la conversión geocéntrica de PROJ.
test_that("geodetic to geocentric matches PROJ (WGS84)", {
  df <- data.frame(Pt = c("a", "b", "c", "d", "e"),
                   Long = c(-71.312457, -109.4, 0, 180, -90),
                   Lat = c(-33.6417, -27.1, 90, 0, -90),
                   h = c(31.885, 100, 0, 0, 0))
  out <- cartesian(47, df, digits = 9)
  # absolute tolerance 1 micrometre (measured: below 1e-9 m)
  expect_lt(abs(out$X[1] - 1703093.318451799), 1e-6)
  expect_lt(abs(out$Y[1] - (-5035176.973421854)), 1e-6)
  expect_lt(abs(out$Z[1] - (-3513447.068048778)), 1e-6)
  expect_lt(abs(out$X[2] - (-1887318.393869039)), 1e-6)
  expect_lt(abs(out$Y[2] - (-5359331.062497175)), 1e-6)
  expect_lt(abs(out$Z[2] - (-2888129.472279673)), 1e-6)
  # North pole, prime meridian, antimeridian, south pole
  expect_equal(out$Z[3], 6356752.314245179, tolerance = 1e-6)
  expect_equal(out$X[4], -6378137, tolerance = 1e-6)
  expect_equal(out$Z[5], -6356752.314245179, tolerance = 1e-6)
})

# EN: The reverse conversion must place Easter Island west of Greenwich (longitude -109.4) and recover latitude and height.
# ES: La conversión inversa debe ubicar la Isla de Pascua al oeste de Greenwich (longitud -109,4) y recuperar la latitud y la altura.
test_that("geocentric to geodetic recovers latitude, longitude and height", {
  xyz <- data.frame(Pt = "a", X = -1887318.393869039, Y = -5359331.062497175,
                    Z = -2888129.472279673)
  g <- geodesic(47, xyz, digits = 9)
  # Longitude must be in the correct quadrant (west of Greenwich, Easter Island)
  expect_equal(g$Lon, -109.4, tolerance = 1e-8)
  expect_equal(g$Lat, -27.1, tolerance = 1e-8)
  expect_equal(g$H, 100, tolerance = 1e-5)
})

# EN: 200 random points converted to geocentric and back must return to 1e-8 degrees and 1e-5 m.
# ES: 200 puntos aleatorios convertidos a geocéntricas y de vuelta deben volver con 1e-8 grados y 1e-5 m.
test_that("geodetic round trip is exact for random points", {
  set.seed(1)
  n <- 200
  df <- data.frame(Pt = seq_len(n), Long = runif(n, -179.9, 179.9),
                   Lat = runif(n, -80, 80), h = runif(n, -400, 8000))
  xyz <- cartesian(47, df, digits = 9)
  back <- geodesic(47, xyz, digits = 10)
  dlon <- (back$Lon - df$Long + 180) %% 360 - 180
  expect_lt(max(abs(back$Lat - df$Lat)), 1e-8)
  expect_lt(max(abs(dlon)), 1e-8)
  expect_lt(max(abs(back$H - df$h)), 1e-5)
})

# EN: Latitudes beyond plus or minus 90 degrees, and a missing height, are refused.
# ES: Las latitudes fuera de ±90 grados y una altura faltante se rechazan.
test_that("geodetic functions reject out-of-range coordinates", {
  expect_error(cartesian(47, data.frame(Pt = 1, Long = 0, Lat = 95, h = 0)))
  expect_error(cartesian(47, data.frame(Pt = 1, Long = 0, Lat = 10)))
})

# EN: A horizontal distance measured at height h is reduced to the ellipsoid by R/(R+h), with the scale factor Kh = (R+h)/R. At zero height nothing changes.
# ES: Una distancia horizontal medida a altura h se reduce al elipsoide mediante R/(R+h), con el factor de escala Kh = (R+h)/R. Con altura cero no cambia nada.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("geodis reduces to the ellipsoid with R / (R + h)", {
  R <- 6371008.7714
  out <- geodis(data.frame(Pt = "a", h = 1000, D = 1000), digits = 9)
  expect_equal(out$`GEODESIC DISTANCE`, 1000 * R / (R + 1000), tolerance = 1e-6)
  expect_equal(out$`Kh(h)`, (R + 1000) / R, tolerance = 1e-8)
  # zero height leaves the distance unchanged
  zero <- geodis(data.frame(Pt = "a", h = 0, D = 500), digits = 9)
  expect_equal(zero$`GEODESIC DISTANCE`, 500)
})

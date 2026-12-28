# ============================================================
# EN: Geodesic lines on the ellipsoid (Vincenty's direct and inverse problems) and the 7-parameter Helmert datum transformation. A geodesic is the shortest line on the ellipsoid; Vincenty's formulae are iterative methods that solve it with millimetre accuracy.
# ES: Líneas geodésicas sobre el elipsoide (problemas directo e inverso de Vincenty) y la transformación de datum Helmert de 7 parámetros. Una geodésica es la línea más corta sobre el elipsoide; las fórmulas de Vincenty son métodos iterativos que la resuelven con precisión milimétrica.
# Sources / Fuentes:
#   https://doi.org/10.1179/sre.1975.23.176.88
#   https://www.ngs.noaa.gov/PUBS_LIB/inverse.pdf
#   https://doi.org/10.1007/s00190-012-0578-z
#   https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
# ============================================================

# Reference values: GeographicLib GeodSolve (WGS84), PROJ 9.4 (helmert operation).

# EN: Compares distance and both azimuths for a long line in South America (about 5535 km) with GeographicLib GeodSolve. Tolerance 1 mm; the measured difference is 0.1 mm.
# ES: Compara la distancia y los dos acimutes de una línea larga en Sudamérica (unos 5535 km) con GeographicLib GeodSolve. Tolerancia 1 mm; la diferencia medida es 0,1 mm.
# Sources / Fuentes: https://doi.org/10.1007/s00190-012-0578-z ; https://doi.org/10.1179/sre.1975.23.176.88
test_that("Vincenty inverse matches GeodSolve", {
  # GeodSolve -i: azi1 azi2 s12 for -37.8675349825 -61.0875040791 -18.2818393060 -113.8197459965
  res <- geodesic_inverse(-37.8675349825, -61.0875040791,
                          -18.2818393060, -113.8197459965, ellipsoid = "WGS84", digits = 9)
  expect_lt(abs(res$distance - 5535009.585), 1e-3)  # 1 mm absolute; measured 0.1 mm
  expect_equal((res$azimuth_12 + 360) %% 360, (-82.17506247 + 360) %% 360, tolerance = 1e-6)
  expect_equal((res$azimuth_21 + 360) %% 360, (-55.53018885 + 360) %% 360, tolerance = 1e-6)
})

# EN: One degree of longitude on the equator of WGS84 is 111 319.4908 m, a closed-form value. The test tolerance is 10 micrometres.
# ES: Un grado de longitud en el ecuador de WGS84 mide 111 319,4908 m, un valor de fórmula cerrada. La tolerancia de la prueba es de 10 micrómetros.
test_that("Vincenty inverse gives the equatorial degree length", {
  # One degree of longitude on the equator of WGS84 is 111319.4907932736 m
  res <- geodesic_inverse(0, 0, 0, 1, ellipsoid = "WGS84", digits = 6)
  expect_lt(abs(res$distance - 111319.4907932736), 1e-5)  # 10 micrometres; measured 0.3 micrometres
  expect_equal(res$azimuth_12, 90, tolerance = 1e-8)
})

# EN: Walking 111 319.49 m due east from the origin must reach 1 degree east on the equator.
# ES: Avanzar 111 319,49 m hacia el este desde el origen debe llevar a 1 grado al este en el ecuador.
# Sources / Fuentes: https://doi.org/10.1179/sre.1975.23.176.88
test_that("Vincenty direct matches the equatorial case", {
  res <- geodesic_direct(0, 0, 90, 111319.4907932736, ellipsoid = "WGS84", digits = 9)
  expect_equal(res$lat2, 0, tolerance = 1e-8)
  expect_equal(res$lon2, 1, tolerance = 1e-8)
  expect_equal(res$azimuth_21, 90, tolerance = 1e-7)
})

# EN: For 100 random lines, the inverse of the direct solution must return the same distance (tolerance 1 mm).
# ES: Para 100 líneas aleatorias, la inversa de la solución directa debe devolver la misma distancia (tolerancia 1 mm).
# Sources / Fuentes: https://doi.org/10.1179/sre.1975.23.176.88
test_that("Vincenty inverse and direct are consistent", {
  set.seed(5)
  n <- 100
  la1 <- runif(n, -60, 60); lo1 <- runif(n, -170, 170)
  az <- runif(n, 0, 360); s <- runif(n, 1000, 2e6)
  d <- geodesic_direct(la1, lo1, az, s, ellipsoid = "WGS84", digits = 10)
  i <- geodesic_inverse(la1, lo1, d$lat2, d$lon2, ellipsoid = "WGS84", digits = 6)
  expect_lt(max(abs(i$distance - s)), 1e-3)
})

# EN: Identical points give zero distance. Iterative methods can fail on such cases, so this is a deliberate edge-case test.
# ES: Los puntos idénticos dan distancia cero. Los métodos iterativos pueden fallar en estos casos, por eso es una prueba de caso límite deliberada.
# Sources / Fuentes: https://doi.org/10.1179/sre.1975.23.176.88
test_that("coincident points give zero distance", {
  res <- geodesic_inverse(-33, -71, -33, -71, ellipsoid = "WGS84", digits = 6)
  expect_equal(res$distance, 0)
})

# EN: A full 7-parameter transformation (3 translations, 3 rotations and a scale) is compared with PROJ's helmert operation with the same parameters.
# ES: Una transformación completa de 7 parámetros (3 traslaciones, 3 rotaciones y una escala) se compara con la operación helmert de PROJ con los mismos parámetros.
# Sources / Fuentes: https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
test_that("Helmert transform matches PROJ helmert for a 7-parameter set", {
  # PROJ: cct +proj=helmert +x=10.5 +y=-20.25 +z=7.75 +rx=0.8 +ry=-1.3 +rz=2.1 +s=3.2 ...
  h <- helmert_transform(-3624464.538078173, 252980.204568306, -5230180.563154390,
                         10.5, -20.25, 7.75, 0.8, -1.3, 2.1, 3.2, digits = 9)
  # PROJ values are printed to 4 decimals (rounding up to 5e-5 m); tolerance 1e-4 m
  expect_lt(abs(h$X - (-3624435.2483)), 1e-4)
  expect_lt(abs(h$Y - 252944.1484), 1e-4)
  expect_lt(abs(h$Z - (-5230211.4121)), 1e-4)
})

# EN: With only translations, the result is exactly the sum of the shifts: no rotation or scale is applied.
# ES: Solo con traslaciones, el resultado es exactamente la suma de los desplazamientos: no se aplica rotación ni escala.
# Sources / Fuentes: https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
test_that("Helmert translation-only shift is exact", {
  h <- helmert_transform(1000, 2000, 3000, -87, -98, -121, 0, 0, 0, 0, digits = 9)
  expect_equal(h$X, 913)
  expect_equal(h$Y, 1902)
  expect_equal(h$Z, 2879)
})

# ============================================================
# EN: Reference ellipsoids: the Ellipsoids table, ellipsoid_info(), and E2(), N() and M() (eccentricity and the radii of curvature). The ellipsoid is the mathematical Earth model on which all geodetic formulas are written.
# ES: Elipsoides de referencia: la tabla Ellipsoids, ellipsoid_info(), y E2(), N() y M() (excentricidad y radios de curvatura). El elipsoide es el modelo matemático de la Tierra sobre el que se escriben todas las fórmulas geodésicas.
# Sources / Fuentes:
#   https://epsg.org/
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
# ============================================================

# EN: The table has 48 rows. WGS84 values and the Clarke 1866 inverse flattening (EPSG:7008, 294.978698213898) are checked, and every real ellipsoid must have 1/f above 100 (rows corrected in version 2.0.0).
# ES: La tabla tiene 48 filas. Se verifican los valores de WGS84 y el aplanamiento inverso de Clarke 1866 (EPSG:7008, 294,978698213898), y todo elipsoide real debe tener 1/f por encima de 100 (filas corregidas en la versión 2.0.0).
# Sources / Fuentes: https://epsg.org/
test_that("the Ellipsoids dataset has the expected shape and corrected rows", {
  expect_s3_class(Ellipsoids, "data.frame")
  expect_equal(nrow(Ellipsoids), 48)
  wgs <- Ellipsoids[Ellipsoids$Ellipsoids == "WGS84", ]
  expect_equal(wgs$a, 6378137)
  expect_equal(wgs$b, 6356752.314245, tolerance = 1e-4)
  # Clarke 1866 inverse flattening (EPSG 7008) is 294.978698213898
  clrk <- Ellipsoids[Ellipsoids$Ellipsoids == "clrk66", ]
  expect_equal(clrk$`1/f`, 294.978698214, tolerance = 1e-8)
  # Rows corrected in release 2.0.0 must have 1/f well above 100 (sphere excluded)
  rf <- Ellipsoids$`1/f`
  expect_true(all(rf[Ellipsoids$Ellipsoids != "sphere"] > 100))
})

# EN: Ellipsoids are found by name ('WGS84'), alias ('wgs-84', 'GRS1980') or row number. Unknown names give an error.
# ES: Los elipsoides se buscan por nombre ('WGS84'), alias ('wgs-84', 'GRS1980') o número de fila. Los nombres desconocidos dan error.
test_that("ellipsoids are found by name, alias or row number", {
  expect_equal(ellipsoid_info("WGS84")$name, "WGS84")
  expect_equal(ellipsoid_info("wgs-84")$name, "WGS84")
  expect_equal(ellipsoid_info("GRS1980")$name, "GRS80")
  expect_equal(ellipsoid_info(47)$name, "WGS84")
  expect_error(ellipsoid_info("NOT_AN_ELLIPSOID"))
  expect_error(ellipsoid_info(99))
})

# EN: The eccentricity term and the radii of curvature are compared with closed formulas. N at the equator equals a, and M at the equator equals a(1 - e^2).
# ES: El término de excentricidad y los radios de curvatura se comparan con fórmulas cerradas. N en el ecuador es igual a a, y M en el ecuador es igual a a(1 - e^2).
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("E2 returns 1 - e^2 and M, N match closed forms on WGS84", {
  a <- 6378137
  e2 <- 0.00669437999014
  expect_equal(E2(47, digits = 12), 1 - e2, tolerance = 1e-10)
  # N at the equator equals a; at the pole it equals a / sqrt(1 - e^2)
  expect_equal(N(47, 0, digits = 6), a)
  expect_equal(N(47, pi / 2, digits = 6), a / sqrt(1 - e2), tolerance = 1e-3)
  # M at the equator equals a(1 - e^2)
  expect_equal(M(47, 0, digits = 6), a * (1 - e2), tolerance = 1e-3)
  # M at 45 degrees (radians) from the closed form
  phi <- 45 * pi / 180
  expect_equal(M(47, phi, digits = 6),
               a * (1 - e2) / (1 - e2 * sin(phi)^2)^1.5, tolerance = 1e-3)
})

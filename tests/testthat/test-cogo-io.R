# ============================================================
# EN: Plane coordinate geometry (COGO): inverse_plane(), forward_plane(), polygon_area(), read_data() and PlotLongLat(). These are the classical surveying calculations: distance and azimuth between two points, the point at a given azimuth and distance, and the area of a polygon.
# ES: Geometría de coordenadas planas (COGO): inverse_plane(), forward_plane(), polygon_area(), read_data() y PlotLongLat(). Son los cálculos clásicos de topografía: distancia y acimut entre dos puntos, el punto a un acimut y distancia dados, y el área de un polígono.
# Sources / Fuentes:
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
#   https://en.wikipedia.org/wiki/Shoelace_formula
# ============================================================

# EN: The inverse problem: from two plane points, get the distance and the azimuth measured clockwise from north. Checks a 3-4-5 triangle and the four cardinal directions.
# ES: El problema inverso: a partir de dos puntos planos se obtienen la distancia y el acimut medido en sentido horario desde el norte. Verifica un triángulo 3-4-5 y los cuatro puntos cardinales.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("inverse_plane gives distance and azimuth clockwise from north", {
  out <- inverse_plane(0, 0, 3, 4, digits = 6)
  expect_equal(out$distance, 5)
  expect_equal(out$azimuth, atan2(3, 4) * 180 / pi, tolerance = 1e-6)
  # due east is 90 degrees, due north is 0
  expect_equal(inverse_plane(0, 0, 10, 0)$azimuth, 90)
  expect_equal(inverse_plane(0, 0, 0, 10)$azimuth, 0)
  # south-west bearing is in 180..270
  expect_equal(inverse_plane(0, 0, -1, -1)$azimuth, 225, tolerance = 1e-8)
})

# EN: Azimuths can be returned in gon (400 per full circle), a unit used in some European surveying.
# ES: Los acimutes pueden devolverse en gon (400 por círculo), unidad usada en algunas topografías europeas.
test_that("inverse_plane accepts gon", {
  out <- inverse_plane(0, 0, 10, 0, units = "gon")
  expect_equal(out$azimuth, 100)
})

# EN: The direct problem (point, azimuth, distance) followed by the inverse problem must return the original distance and azimuth.
# ES: El problema directo (punto, acimut, distancia) seguido del problema inverso debe devolver la distancia y el acimut originales.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("forward_plane is the inverse of inverse_plane", {
  f <- forward_plane(100, 200, 45, 100, digits = 9)
  expect_equal(f$X, 100 + 100 * sin(pi / 4), tolerance = 1e-8)
  expect_equal(f$Y, 200 + 100 * cos(pi / 4), tolerance = 1e-8)
  back <- inverse_plane(100, 200, f$X, f$Y, digits = 9)
  expect_equal(back$distance, 100, tolerance = 1e-8)
  expect_equal(back$azimuth, 45, tolerance = 1e-8)
})

# EN: Area with the shoelace (Gauss area) formula. A 100 m square must give 1 hectare. The sign depends on the vertex order, so the test uses the absolute value for the triangle.
# ES: Área con la fórmula de los cordones (área de Gauss). Un cuadrado de 100 m debe dar 1 hectárea. El signo depende del orden de los vértices, por eso el triángulo se compara en valor absoluto.
# Sources / Fuentes: https://en.wikipedia.org/wiki/Shoelace_formula
test_that("polygon_area uses the shoelace formula", {
  sq <- polygon_area(c(0, 100, 100, 0), c(0, 0, 100, 100))
  expect_equal(sq$area_m2, 10000)
  expect_equal(sq$area_ha, 1)
  tri <- polygon_area(c(0, 4, 0), c(0, 0, 3))
  expect_equal(abs(tri$area_m2), 6)
})

# EN: Reads the bundled example CSV and checks that East and North are numeric and that the point names are kept.
# ES: Lee el CSV de ejemplo incluido y comprueba que East y North son numéricos y que se conservan los nombres de los puntos.
test_that("read_data returns numeric East and North", {
  f <- system.file("extdata", "test.csv", package = "GeodesiCL")
  d <- read_data(f)
  expect_true(is.numeric(d$East))
  expect_true(is.numeric(d$North))
  expect_equal(nrow(d), 9)
  expect_equal(d$Pt[1], "GL01")
})

# EN: Plots points with base graphics on a null device and checks that the points are returned invisibly, so scripts can reuse them.
# ES: Dibuja puntos con gráficos base en un dispositivo nulo y comprueba que los puntos se devuelven de forma invisible, para reutilizarlos en scripts.
test_that("PlotLongLat draws base graphics and returns the points invisibly", {
  pdf(NULL)
  on.exit(dev.off())
  df <- data.frame(Pt = c("a", "b", "c"), Long = c(-71.3, -71.2, -71.25),
                   Lat = c(-33.6, -33.5, -33.7))
  res <- withVisible(PlotLongLat(df))
  expect_false(res$visible)
  expect_equal(res$value$Pt, c("a", "b", "c"))
})

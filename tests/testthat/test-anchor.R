# ============================================================
# EN: Anchors: anchor_coordinate() and anchor_on_datum(). A known point is stored with its datum and converted between datums (WGS84, SIRGAS2000, regional PSAD56). A coordinate is only meaningful with its datum; the same place can differ by hundreds of metres between datums.
# ES: Anclas: anchor_coordinate() y anchor_on_datum(). Un punto conocido se guarda con su datum y se convierte entre datums (WGS84, SIRGAS2000, PSAD56 regional). Una coordenada solo tiene sentido con su datum; el mismo lugar puede diferir cientos de metros entre datums.
# Sources / Fuentes:
#   https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
#   https://www.sirgas.org
#   https://epsg.org/
# ============================================================

# EN: Checks that the anchor keeps its class, its datum name and its WGS84 longitude and latitude, and that print() shows the name.
# ES: Comprueba que el ancla conserva su clase, el nombre de su datum y su longitud y latitud WGS84, y que print() muestra el nombre.
test_that("an anchor stores its datum, WGS84 position and height", {
  a <- anchor_coordinate("CL-01", -71.312457, -33.6417, datum = 4326)
  expect_s3_class(a, "geodesicl_anchor")
  expect_equal(a$datum$name, "WGS84")
  expect_equal(unname(a$wgs84["Long"]), -71.312457, tolerance = 1e-12)
  expect_equal(unname(a$wgs84["Lat"]), -33.6417, tolerance = 1e-12)
  expect_output(print(a), "CL-01")
})

# EN: Converts one point to PSAD56 (Chile, central band) and to SIRGAS2000 and compares with PROJ values; tolerance 1 cm. The conversion uses a 7-parameter Helmert transformation (EPSG method 9606).
# ES: Convierte un punto a PSAD56 (Chile, banda central) y a SIRGAS2000 y compara con valores de PROJ; tolerancia 1 cm. La conversión usa una transformación Helmert de 7 parámetros (método EPSG 9606).
# Sources / Fuentes: https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
test_that("a WGS84 anchor expressed on PSAD56 and SIRGAS matches the validated values", {
  a <- anchor_coordinate("CL-01", -71.312457, -33.6417, datum = 4326)
  p <- anchor_on_datum(a, "PSAD56-CL-C", digits = 4)
  expect_true(abs(p$East - 285717.3627) < 0.01)
  expect_true(abs(p$North - 6275545.3311) < 0.01)
  s <- anchor_on_datum(a, "SIRGAS2000", digits = 4)
  expect_true(abs(s$East - 285534.5198) < 0.01)
  expect_true(abs(s$North - 6275172.0218) < 0.01)
  w <- anchor_on_datum(a, 4326, digits = 4)
  expect_true(abs(w$East - 285534.5198) < 0.01)
})

# EN: Identity check: a point already on PSAD56 converted to PSAD56 must return the same coordinates (tests the geodetic and projection code, not a datum shift).
# ES: Prueba de identidad: un punto ya en PSAD56 convertido a PSAD56 debe devolver las mismas coordenadas (verifica el código geodésico y de proyección, no un cambio de datum).
test_that("an anchor given on PSAD56 round-trips to the same coordinates", {
  a <- anchor_coordinate("CL-02", -70.25, -26.5, datum = "PSAD56-CL-N")
  back <- anchor_on_datum(a, "PSAD56-CL-N", digits = 6)
  expect_true(abs(back$Long - (-70.25)) < 1e-7)
  expect_true(abs(back$Lat - (-26.5)) < 1e-7)
})

# EN: Empty names, latitude 95 degrees, two values in one field, unknown datums and objects that are not anchors must stop with a clear error.
# ES: Nombres vacíos, latitud de 95 grados, dos valores en un campo, datums desconocidos y objetos que no son anclas deben detenerse con un error claro.
test_that("invalid anchors are rejected", {
  expect_error(anchor_coordinate("", 0, 0), "name")
  expect_error(anchor_coordinate("a", 0, 95), "Latitude")
  expect_error(anchor_coordinate("a", c(0, 1), 0), "single number")
  expect_error(anchor_coordinate("a", 0, 0, datum = "NOPE"), "datum")
  expect_error(anchor_on_datum(list(), 4326), "anchor_coordinate")
})

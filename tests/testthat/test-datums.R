# ============================================================
# EN: Datums and the Earth radius: LongLatToUTM(), UTMtoLongLat() with the datums WGS84, SIRGAS2000, PSAD56 and the regional PSAD56 sets for Chile, user-defined datums with make_datum(), the Helmert 7-parameter transformation, and the radius option. A datum defines the reference ellipsoid and its position in space; changing datum changes the coordinates of the same point.
# ES: Datums y radio terrestre: LongLatToUTM(), UTMtoLongLat() con los datums WGS84, SIRGAS2000, PSAD56 y los conjuntos regionales PSAD56 de Chile, datums definidos por el usuario con make_datum(), la transformación Helmert de 7 parámetros, y la opción de radio. Un datum define el elipsoide de referencia y su posición en el espacio; cambiar de datum cambia las coordenadas del mismo punto.
# Sources / Fuentes:
#   https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
#   https://www.sirgas.org
#   https://epsg.org/
#   https://pubs.er.usgs.gov/publication/pp1395
# ============================================================

expect_abs <- function(actual, expected, tol = 0.01) {
  expect_true(all(abs(actual - expected) < tol),
              info = paste("actual:", paste(actual, collapse = ", ")))
}

# Reference values computed with PROJ (cs2cs / EPSG:31979) and explicit
# +towgs84 parameters matching each PSAD56 operation. Tolerance 0.01 m.

# EN: Compares the three Chilean PSAD56 sets (north, central and south bands, EPSG:6971 to 6973) with PROJ values for points in zone 19 south. The sets are chosen by name, not by latitude.
# ES: Compara los tres conjuntos chilenos PSAD56 (bandas norte, central y sur, EPSG:6971 a 6973) con valores de PROJ para puntos de la zona 19 sur. Los conjuntos se eligen por nombre, no por latitud.
# Sources / Fuentes: https://epsg.org/
test_that("PSAD56 Chilean regional sets match PROJ (zone 19 south)", {
  df <- data.frame(Pt = 1:3, Long = c(-71.312457, -70, -69.5),
                   Lat = c(-33.6417, -20, -41))
  c_set <- LongLatToUTM(df, crs = "PSAD56-CL-C", digits = 4)
  expect_abs(c_set$East[1], 285717.3627)
  expect_abs(c_set$North[1], 6275545.3311)
  expect_abs(c_set$East[2], 395575.8861)
  expect_abs(c_set$North[2], 7788577.9178)
  expect_abs(c_set$East[3], 458132.8037)
  expect_abs(c_set$North[3], 5461486.5256)

  s_set <- LongLatToUTM(df[3, ], crs = "PSAD56-CL-S", digits = 4)
  expect_abs(s_set$East, 458133.1466)
  expect_abs(s_set$North, 5461499.0483)

  n_set <- LongLatToUTM(df[2, ], crs = "PSAD56-CL-N", digits = 4)
  expect_abs(n_set$East, 395574.6889)
  expect_abs(n_set$North, 7788582.1489)
})

# EN: Compares the generic PSAD56 (EPSG:1201) and SIRGAS2000 (EPSG:31979) UTM results with PROJ. SIRGAS2000 is the South American datum that replaces PSAD56.
# ES: Compara los resultados UTM de PSAD56 genérico (EPSG:1201) y SIRGAS2000 (EPSG:31979) con PROJ. SIRGAS2000 es el datum sudamericano que reemplaza a PSAD56.
# Sources / Fuentes: https://www.sirgas.org ; https://epsg.org/
test_that("generic PSAD56 matches PROJ and SIRGAS2000 matches EPSG:31979", {
  df <- data.frame(Pt = 1:2, Long = c(-70.5, -68.2), Lat = c(-30.1, -22.4))
  g <- LongLatToUTM(df, crs = "PSAD56", digits = 4)
  expect_abs(g$East, c(355667.3404, 582552.8211))
  expect_abs(g$North, c(6669516.0286, 7523031.2301))

  s <- LongLatToUTM(data.frame(Pt = 1:3, Long = c(-71.312457, -70, -69.5),
                               Lat = c(-33.6417, -20, -41)),
                    crs = "SIRGAS2000", digits = 4)
  expect_abs(s$East, c(285534.5198, 395390.6762, 457949.1590))
  expect_abs(s$North, c(6275172.0218, 7788206.4439, 5461122.5619))
})

# EN: Giving the input datum by name or by code must give the same result.
# ES: Indicar el datum de entrada por nombre o por código debe dar el mismo resultado.
test_that("input datum is applied when given", {
  df <- data.frame(Pt = 1, Long = -71.312457, Lat = -33.6417)
  a <- LongLatToUTM(df, crs = "SIRGAS2000", digits = 4, input_datum = 4326)
  b <- LongLatToUTM(df, crs = "SIRGAS2000", digits = 4, input_datum = "SIRGAS2000")
  expect_equal(a$East, b$East)
})

# EN: Forward and inverse conversion through a regional datum return the original coordinates to 1e-7 degrees.
# ES: La conversión directa e inversa a través de un datum regional devuelve las coordenadas originales con 1e-7 grados.
# Sources / Fuentes: https://pubs.er.usgs.gov/publication/pp1395
test_that("UTM round trip through a regional datum", {
  lon <- c(-71.5, -68.9, -70.1); lat <- c(-30.5, -40.2, -21.7)  # all in zone 19
  u <- LongLatToUTM(data.frame(Pt = 1:3, Long = lon, Lat = lat),
                    crs = "PSAD56-CL-C", digits = 10)
  back <- UTMtoLongLat(data.frame(Pt = 1:3, East = u$East, North = u$North),
                       zone = 19, hemisphere = "south",
                       crs = "PSAD56-CL-C", output_datum = 4326, digits = 9)
  expect_abs(back$Lat, lat, tol = 1e-7)
  expect_abs(back$Long, lon, tol = 1e-7)
})

# EN: Unknown names and unsupported numeric codes must stop with a message about the datum.
# ES: Los nombres desconocidos y los códigos numéricos no soportados deben detenerse con un mensaje sobre el datum.
test_that("unknown datum names raise errors", {
  df <- data.frame(Pt = 1, Long = -70, Lat = -30)
  expect_error(LongLatToUTM(df, crs = "NOPE"), "datum")
  expect_error(LongLatToUTM(df, crs = 32719), "datum")
})

# EN: A user datum is built from an ellipsoid and Helmert parameters. datum_info() must list the built-in datums.
# ES: Un datum de usuario se construye a partir de un elipsoide y parámetros de Helmert. datum_info() debe listar los datums incluidos.
# Sources / Fuentes: https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
test_that("make_datum builds a user datum and datum_info lists the built-ins", {
  d <- make_datum("MyDatum", ellipsoid = "WGS84", dX = 10, dY = -5, dZ = 3)
  expect_s3_class(d, "geodesicl_datum")
  expect_equal(unname(d$helmert["dX"]), 10)
  expect_output(print(d), "MyDatum")
  info <- datum_info()
  expect_true(all(c("WGS84", "SIRGAS2000", "PSAD56", "PSAD56-CL-N",
                    "PSAD56-CL-C", "PSAD56-CL-S") %in% info$name))
  expect_error(make_datum("Bad", ellipsoid = "NOPE"))
})

# EN: A pure 100 m translation along X must move the UTM easting by more than 1 m.
# ES: Una traslación pura de 100 m a lo largo de X debe mover el este UTM más de 1 m.
test_that("a user-defined datum shifts coordinates", {
  d <- make_datum("Shifted", ellipsoid = "WGS84", dX = 100, dY = 0, dZ = 0)
  base <- LongLatToUTM(data.frame(Pt = 1, Long = -70, Lat = -30),
                       crs = 4326, digits = 3)
  moved <- LongLatToUTM(data.frame(Pt = 1, Long = -70, Lat = -30),
                        crs = d, digits = 3)
  expect_gt(abs(moved$East - base$East), 1)
})

# EN: A geodetic position is moved to another datum and back. The inverse Helmert transformation must recover the latitude and longitude with a relative tolerance of 1e-12.
# ES: Una posición geodésica se pasa a otro datum y vuelve. La inversa de Helmert debe recuperar la latitud y la longitud con una tolerancia relativa de 1e-12.
# Sources / Fuentes: https://epsg.org/coord-operation-method_9606/Position-Vector-transformation-geog2D-domain.html
test_that("Helmert inverse round-trips to sub-millimetre", {
  p <- GeodesiCL:::.resolve_datum("PSAD56-CL-N")
  q <- GeodesiCL:::.resolve_datum(4326)
  g <- GeodesiCL:::.datum_shift_llh(-0.5, -1.2, 100, p, q)
  back <- GeodesiCL:::.datum_shift_llh(g$lat, g$lon, g$h, q, p)
  expect_equal(back$lat, -0.5, tolerance = 1e-12)
  expect_equal(back$lon, -1.2, tolerance = 1e-12)
  expect_equal(back$h, 100, tolerance = 1e-3)
})

# EN: The default radius is the IUGG mean radius, 6371008.7714 m. It can be changed with the option GeodesiCL.radius, and an invalid value is refused.
# ES: El radio por defecto es el radio medio de la UGGI, 6371008,7714 m. Se puede cambiar con la opción GeodesiCL.radius, y un valor no válido se rechaza.
# Sources / Fuentes: https://pubs.er.usgs.gov/publication/pp1395
test_that("Earth radius default is 6371008.7714 m and can be overridden", {
  old <- options(GeodesiCL.radius = NULL)
  on.exit(options(old))
  expect_equal(GeodesiCL:::.geo_radius(), 6371008.7714)
  options(GeodesiCL.radius = 6378137)
  expect_equal(GeodesiCL:::.geo_radius(), 6378137)
  expect_error(options(GeodesiCL.radius = -1) , NA)
  expect_error(GeodesiCL:::.geo_radius())
  options(GeodesiCL.radius = NULL)
})

# EN: Changing the radius changes the reduction, and the radius argument of a single call overrides the option.
# ES: Cambiar el radio cambia la reducción, y el argumento radius de una llamada sustituye a la opción.
test_that("the radius option changes reductions and the argument overrides it", {
  old <- options(GeodesiCL.radius = NULL)
  on.exit(options(old))
  default <- grid_distance(10000, scale = 1, height = 5000)
  options(GeodesiCL.radius = 6378137)
  changed <- grid_distance(10000, scale = 1, height = 5000)
  options(GeodesiCL.radius = NULL)
  explicit <- grid_distance(10000, scale = 1, height = 5000, radius = 6378137)
  expect_false(identical(default, changed))
  expect_equal(changed, explicit)
  expect_equal(grid_distance(10000, 1, 5000), default)
})

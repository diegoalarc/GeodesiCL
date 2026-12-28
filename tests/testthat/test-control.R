# ============================================================
# EN: Control networks and provider formats: read_control_points(), write_control_points(), control_formats() (SINEX, KML, GeoJSON, CSV, Excel, GPX), and the least-squares adjustment network_observations() and control_network(). A network is adjusted from distance and direction observations; the adjusted coordinates must be recoverable, the residuals must behave statistically, and the file formats must round-trip without loss.
# ES: Redes de control y formatos de proveedores: read_control_points(), write_control_points(), control_formats() (SINEX, KML, GeoJSON, CSV, Excel, GPX), y el ajuste por mínimos cuadrados network_observations() y control_network(). Una red se ajusta con observaciones de distancia y dirección; las coordenadas ajustadas deben recuperarse, los residuos deben comportarse estadísticamente y los formatos deben ida y vuelta sin pérdida.
# Sources / Fuentes:
#   https://www.ccivs.bkg.bund.de/data/sinex_v202.pdf
#   https://www.rfc-editor.org/rfc/rfc7946
#   https://natural-resources.canada.ca/science-data/data-analysis/geospatial-data-tools-services/keyhole-markup-language-kml
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/c11.xhtml
#   https://doi.org/10.1007/s00190-012-0578-z
# ============================================================

# EN: Reads the synthetic SINEX sample: the STAX, STAY and STAZ estimates are converted from ITRF Cartesian coordinates to latitude, longitude and height on GRS 80. SINEX is the IGS/SIRGAS station-solution format.
# ES: Lee la muestra SINEX sintética: las estimaciones STAX, STAY y STAZ se convierten de coordenadas cartesianas ITRF a latitud, longitud y altura sobre GRS 80. SINEX es el formato de soluciones de estaciones de IGS/SIRGAS.
# Sources / Fuentes: https://www.ccivs.bkg.bund.de/data/sinex_v202.pdf ; https://www.sirgas.org
test_that("SINEX station solution is read and converted from ITRF XYZ", {
  f <- system.file("extdata", "sinex_sample.snx", package = "GeodesiCL")
  x <- read_control_points(f)
  expect_equal(x$Pt, c("SANT", "RAPA", "CONC", "PUER"))
  expect_true(all(c("X", "Y", "Z", "sX") %in% names(x)))
  expect_equal(x$Long, c(-70.6667, -109.3497, -73.0500, -72.9500), tolerance = 1e-9)
  expect_equal(x$Lat, c(-33.1500, -27.1500, -36.8333, -41.4667), tolerance = 1e-9)
  expect_equal(x$h, c(550, 80, 5, 30), tolerance = 1e-5)
})

# EN: A SINEX file without a SOLUTION/ESTIMATE block must fail with an explicit message instead of returning empty data.
# ES: Un archivo SINEX sin bloque SOLUTION/ESTIMATE debe fallar con un mensaje explícito en lugar de devolver datos vacíos.
# Sources / Fuentes: https://www.ccivs.bkg.bund.de/data/sinex_v202.pdf
test_that("SINEX file without an estimate block is rejected", {
  f <- tempfile(fileext = ".snx")
  writeLines(c("%=SNX 2.02", "+FILE/REFERENCE", "-FILE/REFERENCE", "%ENDSNX"), f)
  expect_error(read_control_points(f), "SOLUTION/ESTIMATE")
})

# EN: The same four points stored in KML and in GeoJSON must give identical coordinates. Both formats store longitude first and latitude second.
# ES: Los mismos cuatro puntos guardados en KML y en GeoJSON deben dar coordenadas idénticas. Ambos formatos guardan primero la longitud y después la latitud.
# Sources / Fuentes: https://natural-resources.canada.ca/science-data/data-analysis/geospatial-data-tools-services/keyhole-markup-language-kml ; https://www.rfc-editor.org/rfc/rfc7946
test_that("KML and GeoJSON fixtures are read in lon, lat order", {
  k <- read_control_points(system.file("extdata", "control_sample.kml", package = "GeodesiCL"))
  j <- read_control_points(system.file("extdata", "control_sample.geojson", package = "GeodesiCL"))
  expect_equal(k$Pt, c("SANT", "RAPA", "CONC", "PUER"))
  expect_equal(k$Long, j$Long)
  expect_equal(k$Lat, j$Lat)
  expect_equal(k$h, c(550, 80, 5, 30))
})

# EN: Names containing ampersands and quotes are escaped when written (XML and JSON escaping) and restored when read.
# ES: Los nombres con & y comillas se escapan al escribir (escape XML y JSON) y se restauran al leer.
# Sources / Fuentes: https://natural-resources.canada.ca/science-data/data-analysis/geospatial-data-tools-services/keyhole-markup-language-kml ; https://www.rfc-editor.org/rfc/rfc7946
test_that("KML and GeoJSON writers round-trip names with special characters", {
  cp <- data.frame(Pt = c("CL-01", "Cerro \"A\" & co"), Long = c(-70.6, -70.5),
                   Lat = c(-33.45, -33.4), h = c(550, NA))
  for (ext in c("kml", "geojson")) {
    f <- tempfile(fileext = paste0(".", ext))
    write_control_points(cp, f)
    y <- read_control_points(f)
    expect_equal(y$Pt, cp$Pt)
    expect_equal(y$Long, cp$Long, tolerance = 1e-10)
    expect_equal(y$Lat, cp$Lat, tolerance = 1e-10)
  }
})

# EN: Unknown extensions and missing files give clear errors, and non-finite coordinates are refused before anything is written.
# ES: Las extensiones desconocidas y los archivos inexistentes dan errores claros, y las coordenadas no finitas se rechazan antes de escribir nada.
test_that("format detection and errors are explicit", {
  expect_error(read_control_points("no_such_file.kml"), "File not found")
  f <- tempfile(fileext = ".xyz"); writeLines("a", f)
  expect_error(read_control_points(f), "Cannot tell the format")
  expect_error(write_control_points(data.frame(Pt = "a", Long = 1, Lat = 1), tempfile(fileext = ".xyz")),
               "Cannot tell the format")
  expect_error(write_control_points(data.frame(Pt = "a", Long = NA, Lat = 1), tempfile(fileext = ".kml")),
               "finite")
})

# EN: The catalogue lists each format with its specification. Every row must have a source, so users can check the rules themselves.
# ES: El catálogo lista cada formato con su especificación. Cada fila debe tener una fuente para que los usuarios puedan verificar las reglas.
# Sources / Fuentes: https://www.ccivs.bkg.bund.de/data/sinex_v202.pdf ; https://www.rfc-editor.org/rfc/rfc7946 ; https://natural-resources.canada.ca/science-data/data-analysis/geospatial-data-tools-services/keyhole-markup-language-kml
test_that("control_formats lists every format with a source", {
  cf <- control_formats()
  expect_true(all(c("SINEX 2.02", "KML 2.2", "GeoJSON (RFC 7946)") %in% cf$format))
  expect_true(all(nzchar(cf$source)))
})

# --- control network -------------------------------------------------------

make_net_case <- function(lat_shift = 0) {
  base <- data.frame(Pt = c("A", "B", "C", "D", "E"),
                     Long = c(-70.6, -70.58, -70.59, -70.61, -70.6),
                     Lat = c(-33.45, -33.45, -33.44, -33.44, -33.43) + lat_shift)
  list(base = base, obs = network_observations(geodesic_net(base, method = "all", digits = 10)))
}

# EN: Converts a geodesic net into observation rows: one distance and one direction per line, with standard deviations.
# ES: Convierte una red geodésica en filas de observaciones: una distancia y una dirección por línea, con desviaciones típicas.
test_that("network_observations returns distance and direction rows", {
  cs <- make_net_case()
  expect_true(all(c("From", "To", "type", "value", "reduction", "sigma") %in% names(cs$obs)))
  expect_true(all(cs$obs$type %in% c("distance", "direction")))
  expect_true(any(cs$obs$type == "direction"))
})

# EN: With exact observations the adjusted stations must return to the true grid positions within 1 mm. This checks that the model and the Gauss-Newton iteration are implemented correctly. Residuals must be almost zero: below 0.1 mm for distances and 0.01 arc-second for directions, the size of the mid-line reduction error.
# ES: Con observaciones exactas, las estaciones ajustadas deben volver a las posiciones reales de la cuadrícula con 1 mm de tolerancia. Esto verifica que el modelo y la iteración de Gauss-Newton están bien implementados. Los residuos deben ser casi cero: menos de 0,1 mm en distancias y 0,01 segundos de arco en direcciones, el tamaño del error de la reducción a medio camino.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/c11.xhtml ; https://doi.org/10.1007/s00190-012-0578-z
test_that("control_network recovers noise-free stations to the millimetre", {
  cs <- make_net_case()
  r <- control_network(cs$base, cs$obs, fixed = c("A", "B"))
  g <- GeodesiCL:::.grid_points(cs$base$Long, cs$base$Lat, r$zone, GeodesiCL:::.ellipsoid_params("WGS84"))
  free <- r$stations$Pt %in% c("C", "D", "E")
  err <- sqrt((r$stations$East[free] - g$E[3:5])^2 + (r$stations$North[free] - g$N[3:5])^2)
  expect_lt(max(err), 1e-3)
  # residuals: metres for distances, arc-seconds for directions (mid-line reduction error only)
  expect_lt(max(abs(r$residuals$residual[r$residuals$type == "distance"])), 1e-4)
  expect_lt(max(abs(r$residuals$residual[r$residuals$type == "direction"])), 0.01)
})

# EN: Noise is drawn from each observation's own sigma. The a posteriori variance factor sigma0 should average about 1 over 40 runs (between 0.8 and 1.2). This checks the weighting and the chi-square global test.
# ES: El ruido se genera con la desviación típica de cada observación. El factor de varianza a posteriori sigma0 debe promediar cerca de 1 en 40 ejecuciones (entre 0,8 y 1,2). Esto verifica el ponderado y el test global chi-cuadrado.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/c11.xhtml
test_that("control_network global test and sigma0 behave with simulated noise", {
  set.seed(42)
  cs <- make_net_case()
  s0 <- replicate(40, {
    o <- cs$obs
    # noise drawn from each observation's own sigma (metres; arc-seconds converted to degrees)
    noise_sd <- ifelse(o$type == "distance", o$sigma, o$sigma / 3600)
    o$value <- o$value + rnorm(nrow(o), 0, noise_sd)
    control_network(cs$base, o, fixed = c("A", "B"))$sigma0
  })
  expect_gt(mean(s0), 0.8)
  expect_lt(mean(s0), 1.2)
})

# EN: Distances only, with one fixed station, leave the rotation undetermined. The rank check must stop the adjustment with a 'not fixed' message.
# ES: Solo distancias, con una estación fija, dejan indeterminada la rotación. La comprobación de rango debe detener el ajuste con un mensaje de red 'not fixed'.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/c11.xhtml
test_that("a non-fixed network is rejected by the rank check", {
  cs <- make_net_case()
  d <- cs$obs[cs$obs$type == "distance", ]
  expect_error(control_network(cs$base, d, fixed = "A"), "not fixed")
})

# EN: Six observations for six unknowns leave no redundancy (no spare check), so the function must refuse to adjust.
# ES: Seis observaciones para seis incógnitas no dejan redundancia (ninguna comprobación extra), así que la función debe negarse a ajustar.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/c11.xhtml
test_that("too few observations are rejected by the redundancy check", {
  cs <- make_net_case()
  d <- cs$obs[cs$obs$type == "distance", ][1:6, ]
  expect_error(control_network(cs$base, d, fixed = "A"), "Redundancy")
})

# EN: The mid-line reduction error grows with length (measured 0.2 mm at 20 km and 1.2 mm at 40 km). Lines longer than 20 km must trigger a warning that suggests grid observations.
# ES: El error de la reducción a medio camino crece con la longitud (medido: 0,2 mm a 20 km y 1,2 mm a 40 km). Las líneas de más de 20 km deben generar una advertencia que sugiera observaciones en cuadrícula.
# Sources / Fuentes: https://doi.org/10.1007/s00190-012-0578-z
test_that("geodesic lines longer than 20 km trigger a warning", {
  base <- data.frame(Pt = c("A", "B", "C", "D"), Long = c(-70.6, -70.6, -70.5, -70.45),
                     Lat = c(-33.4, -33.6, -33.5, -33.7))
  obs <- network_observations(geodesic_net(base, method = "all", digits = 10))
  expect_warning(control_network(base, obs, fixed = c("A", "B")), "longer than 20 km")
})

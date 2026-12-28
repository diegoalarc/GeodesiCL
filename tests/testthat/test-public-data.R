# ============================================================
# EN: Public coordinate services: a JSON reader written in base R, the USGS earthquake service (FDSN event API), the Wikidata SPARQL endpoint, and citation helpers. Public data must always carry its source, licence and retrieval date. The test files are synthetic samples, not real downloads.
# ES: Servicios públicos de coordenadas: un lector JSON escrito en R base, el servicio de sismos de USGS (API FDSN de eventos), el endpoint SPARQL de Wikidata, y funciones de cita. Los datos públicos deben llevar siempre su fuente, licencia y fecha de consulta. Los archivos de prueba son muestras sintéticas, no descargas reales.
# Sources / Fuentes:
#   https://www.rfc-editor.org/rfc/rfc8259
#   https://earthquake.usgs.gov/fdsnws/event/1/
#   https://query.wikidata.org/
#   https://creativecommons.org/publicdomain/zero/1.0/
#   https://www.rfc-editor.org/rfc/rfc7946
# ============================================================

usgs <- system.file("extdata", "usgs_sample.geojson", package = "GeodesiCL")
wiki <- system.file("extdata", "wikidata_sample.json", package = "GeodesiCL")

# EN: The JSON parser must handle nested objects and arrays, numbers with exponents, escape sequences, Unicode (including an emoji written as a surrogate pair) and null, and must reject malformed text. The grammar is defined in RFC 8259.
# ES: El analizador JSON debe manejar objetos y arreglos anidados, números con exponente, secuencias de escape, Unicode (incluido un emoji escrito como par sustituto) y null, y rechazar texto mal formado. La gramática está definida en RFC 8259.
# Sources / Fuentes: https://www.rfc-editor.org/rfc/rfc8259
test_that("the JSON reader handles objects, arrays, escapes, unicode and null", {
  x <- .json_parse('{"a":[1,-2.5e1,true,null,"x\\u00e9\\ud83d\\ude00"],"b":{},"c":"q\\"\\n"}')
  expect_equal(x$a[[1]], 1)
  expect_equal(x$a[[2]], -25)
  expect_true(x$a[[3]])
  expect_null(x$a[[4]])
  expect_equal(x$a[[5]], "x\u00e9\U0001F600")
  expect_equal(x$b, list())
  expect_equal(x$c, "q\"\n")
  expect_error(.json_parse('{"a" 1}'), "JSON parse error")
  expect_error(.json_parse("[1,2"), "JSON parse error")
  expect_error(.json_parse("[1] x"), "trailing")
})

# EN: The synthetic USGS sample is parsed. A missing magnitude or depth becomes NA instead of an error, times become UTC POSIXct values, and the licence is recorded. The real service is documented at the FDSN page.
# ES: Se analiza la muestra sintética de USGS. Una magnitud o profundidad faltante se convierte en NA en lugar de error, los tiempos pasan a valores POSIXct en UTC, y se registra la licencia. El servicio real está documentado en la página FDSN.
# Sources / Fuentes: https://earthquake.usgs.gov/fdsnws/event/1/
test_that("USGS GeoJSON is parsed into a data frame with missing values kept", {
  eq <- fetch_usgs_earthquakes("2024-01-01", "2024-02-01", file = usgs)
  expect_equal(nrow(eq), 3L)
  expect_equal(eq$Pt, c("sample0001", "sample0002", "sample0003"))
  expect_equal(eq$Long, c(-70.6, -71.3, -68.9))
  expect_equal(eq$Lat, c(-33.4, -27.1, -41.2))
  expect_equal(eq$mag[1:2], c(5.2, 4.6))
  expect_true(is.na(eq$mag[3]))
  expect_true(is.na(eq$depth_km[3]))
  expect_s3_class(eq$time, "POSIXct")
  expect_equal(format(eq$time[1], "%Y-%m-%d", tz = "UTC"), "2024-01-01")
  expect_equal(eq$place[2], 'synthetic sample, "escaped" name, Chile')
  expect_equal(attr(eq, "license"), "U.S. Government work, public domain (acknowledge the USGS)")
})

# EN: Start dates after end dates, non-numeric magnitudes and malformed bounding boxes are refused. The query string is stored so the analysis can be repeated.
# ES: Las fechas de inicio posteriores al final, las magnitudes no numéricas y las cajas de búsqueda mal formadas se rechazan. La consulta se guarda para poder repetir el análisis.
# Sources / Fuentes: https://earthquake.usgs.gov/fdsnws/event/1/
test_that("USGS requests are validated and the query is recorded", {
  expect_error(fetch_usgs_earthquakes("2024-02-01", "2024-01-01", file = usgs), "later")
  expect_error(fetch_usgs_earthquakes("2024-01-01", "2024-02-01", minmagnitude = "5", file = usgs), "single number")
  expect_error(fetch_usgs_earthquakes("2024-01-01", "2024-02-01", bbox = c(1, 2), file = usgs), "bbox")
  eq <- fetch_usgs_earthquakes("2024-01-01", "2024-02-01", minmagnitude = 5, file = usgs)
  expect_match(attr(eq, "query"), "minmagnitude=5", fixed = TRUE)
  expect_error(fetch_usgs_earthquakes("2024-01-01", "2024-02-01", file = "no_such_file.geojson"), "not found")
})

# EN: An empty FeatureCollection gives zero rows; a document without a 'features' member is rejected.
# ES: Una FeatureCollection vacía da cero filas; un documento sin el miembro 'features' se rechaza.
# Sources / Fuentes: https://www.rfc-editor.org/rfc/rfc7946 ; https://earthquake.usgs.gov/fdsnws/event/1/
test_that("USGS responses without features are rejected, empty ones are fine", {
  tmp <- tempfile(fileext = ".geojson")
  writeLines('{"type":"FeatureCollection","features":[]}', tmp)
  expect_equal(nrow(fetch_usgs_earthquakes("2024-01-01", "2024-02-01", file = tmp)), 0L)
  writeLines('{"oops":1}', tmp)
  expect_error(fetch_usgs_earthquakes("2024-01-01", "2024-02-01", file = tmp), "features")
  unlink(tmp)
})

# EN: Wikidata items without coordinates are dropped, labels with accents are kept, and the CC0 licence is recorded.
# ES: Los ítems de Wikidata sin coordenadas se descartan, las etiquetas con tildes se conservan, y se registra la licencia CC0.
# Sources / Fuentes: https://query.wikidata.org/ ; https://creativecommons.org/publicdomain/zero/1.0/
test_that("Wikidata SPARQL JSON is parsed; items without coordinates are dropped", {
  w <- fetch_wikidata_coordinates("SELECT ?item ?coord WHERE { ?item wdt:P625 ?coord }", file = wiki)
  expect_equal(w$Pt, c("Q1001", "Q1002", "Q1003"))
  expect_equal(w$Long, c(-70.6483, -71.3125, -68.9))
  expect_equal(w$Lat, c(-33.4489, -27.1, -41.2))
  expect_equal(w$label[2], "Synthetic test point B \u00e9")
  expect_true(is.na(w$label[3]))
  expect_match(attr(w, "license"), "CC0")
})

# EN: The query must be a single string that is a SELECT query.
# ES: La consulta debe ser una sola cadena y una consulta SELECT.
# Sources / Fuentes: https://query.wikidata.org/
test_that("Wikidata input is validated", {
  expect_error(fetch_wikidata_coordinates("ASK { ?s ?p ?o }", file = wiki), "SELECT")
  expect_error(fetch_wikidata_coordinates(c("SELECT", "x"), file = wiki), "single")
})

# EN: The citation includes the source, the retrieval date, the URL and the licence, which is what a paper needs to cite open data.
# ES: La cita incluye la fuente, la fecha de consulta, la URL y la licencia, lo que necesita un artículo para citar datos abiertos.
# Sources / Fuentes: https://earthquake.usgs.gov/fdsnws/event/1/ ; https://query.wikidata.org/
test_that("citations carry source, date, URL and licence", {
  eq <- fetch_usgs_earthquakes("2024-01-01", "2024-02-01", file = usgs)
  cit <- cite_public_data(eq)
  expect_match(cit, "U.S. Geological Survey")
  expect_match(cit, "Data retrieved \\d{4}-\\d{2}-\\d{2}")
  expect_match(cit, "public domain")
  expect_error(cite_public_data(data.frame(a = 1)), "no source")
})

# EN: Two services are listed, each with an HTTPS link to its terms of use.
# ES: Se listan dos servicios, cada uno con un enlace HTTPS a sus condiciones de uso.
# Sources / Fuentes: https://earthquake.usgs.gov/fdsnws/event/1/ ; https://query.wikidata.org/
test_that("the source catalogue lists both services", {
  s <- public_data_sources()
  expect_equal(nrow(s), 2L)
  expect_true(all(grepl("^https://", s$terms_url)))
})

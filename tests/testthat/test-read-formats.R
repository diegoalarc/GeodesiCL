# ============================================================
# EN: Reading tabular data with base R only: CSV (automatic separator and decimal-comma detection), Excel .xlsx (read natively from the zip and XML parts), GPX waypoints, and writing CSV. Column names are standardised to Pt, East, North, Long, Lat and h.
# ES: Lectura de datos tabulares solo con R base: CSV (detección automática del separador y de la coma decimal), Excel .xlsx (leído directamente de las partes zip y XML), waypoints GPX, y escritura de CSV. Los nombres de columna se estandarizan a Pt, East, North, Long, Lat y h.
# Sources / Fuentes:
#   https://www.rfc-editor.org/rfc/rfc4180
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
#   https://www.topografix.com/GPX/1/1/
#   https://www.ecma-international.org/publications-and-standards/standards/ecma-376/
# ============================================================

ext <- function(f) system.file("extdata", f, package = "GeodesiCL")

# EN: The example CSV has 9 points. Values are rounded by read_points() according to its digits argument.
# ES: El CSV de ejemplo tiene 9 puntos. Los valores los redondea read_points() según su argumento digits.
# Sources / Fuentes: https://www.rfc-editor.org/rfc/rfc4180
test_that("CSV is read and standardised", {
  d <- read_points(ext("test.csv"))
  expect_equal(nrow(d), 9)
  expect_equal(names(d), c("Pt", "East", "North"))
  expect_equal(d$Pt[1], "GL01")
  expect_equal(d$East[1], 374795.2, tolerance = 1e-6)  # rounded to 4 digits: 374795.176
})

# EN: A semicolon-separated file with decimal commas is detected automatically. RFC 4180 uses commas as separators, but many European exports use semicolons.
# ES: Un archivo separado por punto y coma con decimales con coma se detecta automáticamente. RFC 4180 usa la coma como separador, pero muchas exportaciones europeas usan punto y coma.
# Sources / Fuentes: https://www.rfc-editor.org/rfc/rfc4180
test_that("semicolon CSV with decimal comma is detected", {
  d <- read_points(ext("test_semicolon.csv"))
  expect_equal(names(d), c("Pt", "East", "North", "h"))
  expect_equal(d$East[1], 285534.52, tolerance = 1e-6)
  expect_equal(d$h[2], 32.4, tolerance = 1e-6)
})

# EN: The .xlsx file is read without external packages, including the shared-strings table, several sheets and accented text. An .xlsx file is a zip of XML parts (ECMA-376).
# ES: El archivo .xlsx se lee sin paquetes externos, incluidas la tabla de cadenas compartidas, varias hojas y el texto con tildes. Un .xlsx es un zip de partes XML (ECMA-376).
# Sources / Fuentes: https://www.ecma-international.org/publications-and-standards/standards/ecma-376/
test_that("Excel workbook is read natively, including shared strings and sheets", {
  d <- read_points(ext("test.xlsx"))
  expect_equal(nrow(d), 9)
  expect_equal(d$Pt[9], "GL09")
  expect_true(is.numeric(d$North))
  s2 <- read_points(ext("test.xlsx"), sheet = 2)
  expect_equal(s2$Pt, "Bah\u00eda")          # accented text from the shared strings table
  expect_equal(s2$East, 300000.5)
  expect_equal(s2$h, 123.4)
  expect_error(read_points(ext("test.xlsx"), sheet = 9), "does not exist")
})

# EN: GPX waypoints are read, and an escaped ampersand in a name is decoded back to '&'. GPX 1.1 is the GPS exchange format.
# ES: Se leen los waypoints GPX, y un & escapado en un nombre se decodifica de vuelta a '&'. GPX 1.1 es el formato de intercambio GPS.
# Sources / Fuentes: https://www.topografix.com/GPX/1/1/
test_that("GPX waypoints are read with decoded names", {
  d <- read_points(ext("test.gpx"))
  expect_equal(nrow(d), 2)
  expect_equal(d$Pt, c("Santiago & base", "Rapa Nui"))
  expect_equal(d$Long[1], -71.312457, tolerance = 1e-6)
  expect_equal(d$Lat[2], -27.1, tolerance = 1e-9)
  expect_equal(d$h[1], 31.885, tolerance = 1e-6)
})

# EN: Without a name column, the points are numbered 1, 2, ...
# ES: Sin columna de nombre, los puntos se numeran 1, 2, ...
test_that("point numbers are created when the file has no name column", {
  f <- tempfile(fileext = ".csv")
  writeLines(c("East,North", "1000,2000", "1010,2010"), f)
  d <- read_points(f)
  expect_equal(d$Pt, c("1", "2"))
})

# EN: Column names such as lon, lat and alt are recognised and standardised to Long, Lat and h.
# ES: Nombres de columna como lon, lat y alt se reconocen y se estandarizan a Long, Lat y h.
test_that("geographic columns are recognised", {
  f <- tempfile(fileext = ".csv")
  writeLines(c("name,lon,lat,alt", "A,-71.3,-33.6,500"), f)
  d <- read_points(f)
  expect_equal(names(d), c("Pt", "Long", "Lat", "h"))
})

# EN: Unsupported extensions, missing coordinate columns and missing files each give a clear message.
# ES: Las extensiones no soportadas, las columnas de coordenadas ausentes y los archivos inexistentes dan cada uno un mensaje claro.
test_that("unsupported files and missing columns give clear errors", {
  f <- tempfile(fileext = ".shp")
  file.create(f)
  expect_error(read_points(f), "Unsupported file type")
  g <- tempfile(fileext = ".csv")
  writeLines(c("a,b", "1,2"), g)
  expect_error(read_points(g), "coordinate columns")
  expect_error(read_points("does_not_exist.csv"), "existing file")
})

# EN: Writing a CSV and reading it back gives the same values. write_points() writes CSV only, not Excel.
# ES: Escribir un CSV y volver a leerlo da los mismos valores. write_points() escribe solo CSV, no Excel.
# Sources / Fuentes: https://www.rfc-editor.org/rfc/rfc4180
test_that("write_points writes CSV that reads back", {
  d <- read_points(ext("test.csv"))
  f <- tempfile(fileext = ".csv")
  write_points(d, f)
  back <- read_points(f)
  expect_equal(back$East, d$East)
  expect_equal(back$Pt, d$Pt)
  expect_error(write_points(d, tempfile(fileext = ".xlsx")), "Only CSV")
})

# EN: Extra columns such as spectral bands and class labels are kept, because the classification functions use them.
# ES: Se conservan columnas extra como bandas espectrales y etiquetas de clase, porque las funciones de clasificación las usan.
test_that("extra columns such as spectral bands are kept", {
  f <- tempfile(fileext = ".csv")
  writeLines(c("Pt,East,North,B04,B08,class", "p1,1000,2000,400,4200,forest",
               "p2,1010,2010,2500,3000,bare"), f)
  d <- read_points(f)
  expect_equal(names(d), c("Pt", "East", "North", "B04", "B08", "class"))
  expect_equal(d$B08, c(4200, 3000))
  expect_equal(d$class, c("forest", "bare"))
})

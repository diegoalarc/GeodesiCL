# ============================================================
# EN: Degrees, minutes and seconds (DMS): sexagesimal(), radians() and dd_to_dms(). Field data often comes in DMS, while the calculations use decimal degrees or radians. The sign of a negative coordinate applies to all its parts.
# ES: Grados, minutos y segundos (GMS): sexagesimal(), radians() y dd_to_dms(). Los datos de campo suelen venir en GMS, mientras que los cálculos usan grados decimales o radianes. El signo de una coordenada negativa se aplica a todas sus partes.
# Sources / Fuentes:
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
# ============================================================

# EN: A negative DMS value keeps its sign for all three parts. The example -33 38' 30.123456" is -33.641701 decimal degrees.
# ES: Un valor GMS negativo conserva su signo en sus tres partes. El ejemplo -33° 38' 30,123456" equivale a -33,641701 grados decimales.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("sexagesimal keeps the sign of negative coordinates", {
  # -33 38' 30.123456" = -33.641701 (decimal degrees)
  expect_equal(sexagesimal(-33, 38, 30.123456, digits = 6), -33.641701, tolerance = 1e-9)
  # -71 18' 44.86475" = -71.312457
  # -71 18' 44.86475" = -71.3124624 (not the -71.312457 used for coordinates)
  expect_equal(sexagesimal(-71, 18, 44.86475, digits = 7), -71.3124624, tolerance = 1e-7)
  expect_equal(sexagesimal(33, 38, 30.12, digits = 6), 33.641700, tolerance = 1e-9)
})

# EN: A single value in degrees passes through unchanged, and vectors of degrees, minutes and seconds are converted element by element.
# ES: Un valor solo en grados pasa sin cambios, y los vectores de grados, minutos y segundos se convierten elemento a elemento.
test_that("sexagesimal handles a degrees-only input and vectors", {
  expect_equal(sexagesimal(-45), -45)
  expect_equal(sexagesimal(c(10, -20), c(30, 30), c(0, 0), digits = 6),
               c(10.5, -20.5))
})

# EN: Converts DMS to radians, the unit used by the trigonometric formulas in the package.
# ES: Convierte GMS a radianes, la unidad que usan las fórmulas trigonométricas del paquete.
test_that("radians converts degrees-minutes-seconds correctly", {
  # 33 38' 30.12" = 33.6417 degrees
  expect_equal(radians(33, 38, 30.12, digits = 8), 33.6417 * pi / 180, tolerance = 1e-7)
  expect_equal(radians(-33, 38, 30.12, digits = 8), -33.6417 * pi / 180, tolerance = 1e-7)
  expect_equal(radians(180, digits = 8), pi, tolerance = 1e-7)
})

# EN: Decimal degrees are split into sign, degrees, minutes and seconds, and rebuilt to the same value.
# ES: Los grados decimales se separan en signo, grados, minutos y segundos, y se reconstruyen con el mismo valor.
test_that("dd_to_dms round-trips with sexagesimal", {
  out <- dd_to_dms(-33.641700, digits = 6)
  expect_equal(out$sign, -1)
  expect_equal(out$degrees, 33)
  expect_equal(out$minutes, 38)
  expect_equal(out$seconds, 30.12, tolerance = 1e-4)
  back <- sexagesimal(-out$degrees, out$minutes, out$seconds, digits = 6)
  expect_equal(back, -33.6417, tolerance = 1e-6)
})

# EN: Rounding 59.99999 seconds to 4 decimals gives 60.0000, which must carry into the minutes and degrees (11 degrees, 0 minutes, 0 seconds).
# ES: Redondear 59,99999 segundos a 4 decimales da 60,0000, que debe pasar a minutos y grados (11 grados, 0 minutos, 0 segundos).
test_that("dd_to_dms carries 60 seconds into minutes", {
  # 10 59' 59.99999" rounds to 60.0000" at 4 digits, which must carry
  out <- dd_to_dms(10 + 59 / 60 + 59.99999 / 3600, digits = 4)
  expect_equal(out$degrees, 11)
  expect_equal(out$minutes, 0)
  expect_equal(out$seconds, 0)
})

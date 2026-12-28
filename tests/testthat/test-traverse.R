# ============================================================
# EN: Traverses and bearings: traverse_bowditch() distributes the misclosure of a closed traverse by the Bowditch (compass) rule, and azimuth_to_bearing() and bearing_to_azimuth() convert between azimuths and quadrant bearings. A traverse closes when it returns to its start; any difference is the misclosure.
# ES: Poligonales y rumbos: traverse_bowditch() reparte el error de cierre de una poligonal cerrada por la regla de Bowditch (de la brújula), y azimuth_to_bearing() y bearing_to_azimuth() convierten entre acimutes y rumbos por cuadrante. Una poligonal cierra cuando vuelve a su punto de partida; la diferencia es el error de cierre.
# Sources / Fuentes:
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
# ============================================================

# EN: A closed square of four 100 m legs is adjusted so the last point returns to the start. The corrections must sum to minus the misclosure, and the perimeter (400 m) and precision are reported.
# ES: Un cuadrado cerrado de cuatro lados de 100 m se ajusta para que el último punto vuelva al inicio. Las correcciones deben sumar lo contrario del error de cierre, y se informan el perímetro (400 m) y la precisión.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("a closed square adjusts to the starting point", {
  legs <- data.frame(Pt = c("B", "C", "D", "A"),
                     Azimuth = c(90, 180, 270, 0.5),
                     Distance = c(100, 100, 100, 100))
  adj <- traverse_bowditch(legs, x0 = 1000, y0 = 2000, digits = 8)
  expect_equal(adj$East[4], 1000, tolerance = 1e-6)
  expect_equal(adj$North[4], 2000, tolerance = 1e-6)
  # corrections sum to minus the misclosure
  expect_lt(abs(sum(adj$vE) + sum(adj$dE)), 1e-6)
  expect_lt(abs(sum(adj$vN) + sum(adj$dN)), 1e-6)
  expect_equal(attr(adj, "perimeter"), 400)
  expect_equal(attr(adj, "misclosure"), sqrt(sum(adj$dE)^2 + sum(adj$dN)^2), tolerance = 1e-6)
  expect_equal(attr(adj, "precision"), round(400 / attr(adj, "misclosure")))
})

# EN: A traverse with no errors has zero misclosure. Its precision is limited only by floating-point arithmetic.
# ES: Una poligonal sin errores tiene error de cierre cero. Su precisión solo está limitada por la aritmética de punto flotante.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("a perfect traverse has zero misclosure", {
  legs <- data.frame(Pt = c("B", "C", "D", "A"), Azimuth = c(90, 180, 270, 0),
                     Distance = c(50, 50, 50, 50))
  adj <- traverse_bowditch(legs, 0, 0, digits = 8)
  expect_equal(attr(adj, "misclosure"), 0, tolerance = 1e-8)
  expect_gt(attr(adj, "precision"), 1e9)   # misclosure is floating-point noise
})

# EN: A missing distance and a negative distance are refused with clear messages.
# ES: Una distancia faltante y una distancia negativa se rechazan con mensajes claros.
test_that("traverse input is checked", {
  expect_error(traverse_bowditch(data.frame(Pt = "A", Azimuth = 0)), "Distance")
  expect_error(traverse_bowditch(data.frame(Pt = "A", Azimuth = 0, Distance = -5)), "positive")
})

# EN: Azimuths are converted to quadrant bearings such as N 45 E, and back, with random values. Bearings outside 0 to 90 degrees and bearings without N or S are refused.
# ES: Los acimutes se convierten a rumbos por cuadrante como N 45 E, y de vuelta, con valores aleatorios. Los rumbos fuera de 0 a 90 grados y los rumbos sin N o S se rechazan.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("azimuths convert to quadrant bearings and back", {
  expect_true(grepl("^N 45", azimuth_to_bearing(45.5)))
  expect_true(grepl("E$", azimuth_to_bearing(45.5)))
  expect_true(grepl("^S 20", azimuth_to_bearing(200)))
  expect_true(grepl("W$", azimuth_to_bearing(200)))
  expect_true(grepl("^N 00", azimuth_to_bearing(359.9)))
  expect_equal(bearing_to_azimuth("N 45 30 00 E"), 45.5)
  expect_equal(bearing_to_azimuth("S 10 15 20 W"), 180 + 10 + 15 / 60 + 20 / 3600, tolerance = 1e-9)
  expect_equal(bearing_to_azimuth("N 10 E"), 10)
  set.seed(2)
  az <- runif(50, 0, 359.9)
  back <- bearing_to_azimuth(azimuth_to_bearing(az, digits = 4))
  expect_lt(max(abs((back - az + 180) %% 360 - 180)), 1e-3)
  expect_error(bearing_to_azimuth("45 E"), "N or S")
  expect_error(bearing_to_azimuth("N 95 E"), "between 0 and 90")
})

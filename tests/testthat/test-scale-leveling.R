# ============================================================
# EN: Levelling and scale: arc-to-chord correction (arch), UTM scale factor (scalfactor), curvature and refraction, trigonometric levelling (trig_leveling), orthometric height (ortho_height), and the elevation and combined factors. Distances on the ground must be reduced to the projection and to the ellipsoid before they are used in a grid.
# ES: Nivelación y escala: corrección arco-cuerda (arch), factor de escala UTM (scalfactor), curvatura y refracción, nivelación trigonométrica (trig_leveling), altura ortométrica (ortho_height), y los factores de elevación y combinado. Las distancias sobre el terreno deben reducirse a la proyección y al elipsoide antes de usarlas en una cuadrícula.
# Sources / Fuentes:
#   https://pubs.er.usgs.gov/publication/pp1395
#   https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
#   https://doi.org/10.1007/s00190-011-0445-3
# ============================================================

R_MEAN <- 6371008.7714

# EN: The arc-chord correction matches its exact formula, and its series approximation C^3/(24 R^2). The omitted term 3 C^5/(640 R^4) is the only remaining difference.
# ES: La corrección arco-cuerda coincide con su fórmula exacta y con la aproximación en serie C^3/(24 R^2). El término omitido 3 C^5/(640 R^4) es la única diferencia restante.
# Sources / Fuentes: https://pubs.er.usgs.gov/publication/pp1395
test_that("arch matches the exact arc-chord difference", {
  C <- 50000
  exact <- 2 * R_MEAN * asin(C / (2 * R_MEAN)) - C   # exact S - C
  out <- arch(C, digits = 12)
  expect_equal(out$`ARCO (S)`, C^3 / (24 * R_MEAN^2), tolerance = 1e-9)
  # the omitted next term of the series is 3 C^5 / (640 R^4) (about 9e-7 m here)
  next_term <- 3 * C^5 / (640 * R_MEAN^4)
  expect_lt(abs((exact - out$`ARCO (S)`) - next_term), 1e-10)
  # ppm is the arc-chord difference relative to the chord
  expect_equal(out$PPM, exact / C * 1e6, tolerance = 1e-3)
})

# EN: Doubling the chord multiplies the correction by 8, the cube law.
# ES: Duplicar la cuerda multiplica la corrección por 8, la ley del cubo.
# Sources / Fuentes: https://pubs.er.usgs.gov/publication/pp1395
test_that("arch is vectorised and grows with the cube of the chord", {
  out <- arch(c(1000, 2000), digits = 12)
  expect_equal(out$`ARCO (S)`[2] / out$`ARCO (S)`[1], 8, tolerance = 1e-6)
})

# EN: On the central meridian the UTM scale is 0.9996, so 1000 m on the ground is 999.6 m on the grid (a difference of -0.4 m).
# ES: En el meridiano central la escala UTM es 0,9996, así que 1000 m sobre el terreno son 999,6 m en la cuadrícula (diferencia de -0,4 m).
# Sources / Fuentes: https://pubs.er.usgs.gov/publication/pp1395 ; https://doi.org/10.1007/s00190-011-0445-3
test_that("scalfactor returns the UTM scale factor and grid-ground difference", {
  out <- scalfactor(data.frame(Pt = "a", East = 500000, Geodist = 1000), digits = 9)
  expect_equal(out$`K UTM`, 0.9996, tolerance = 1e-8)
  expect_equal(out$`D UTM`, 999.6, tolerance = 1e-9)
  expect_equal(out$`DIF D-S`, -0.4, tolerance = 1e-9)
})

# EN: The scale grows with the square of the distance from the central meridian, using the approximate formula 0.9996 (1 + x^2 / 2R^2) that the test checks.
# ES: La escala crece con el cuadrado de la distancia al meridiano central, usando la fórmula aproximada 0,9996 (1 + x^2 / 2R^2) que verifica la prueba.
# Sources / Fuentes: https://pubs.er.usgs.gov/publication/pp1395
test_that("scalfactor increases away from the central meridian", {
  out <- scalfactor(data.frame(Pt = "a", East = 224200, Geodist = 1000), digits = 9)
  x <- 500000 - 224200
  expect_equal(out$`K UTM`, 0.9996 * (1 + x^2 / (2 * R_MEAN^2)), tolerance = 1e-8)
  expect_equal(out$X, x, tolerance = 1e-9)
})

# EN: The curvature and refraction correction is (1 - k) D^2 / (2R), with the refraction coefficient k = 0.13 as a typical value.
# ES: La corrección por curvatura y refracción es (1 - k) D^2 / (2R), con el coeficiente de refracción k = 0,13 como valor típico.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("curvature and refraction use (1 - k) D^2 / (2R)", {
  expect_equal(curvature_refraction(1000, k = 0.13), (1 - 0.13) * 1e6 / (2 * R_MEAN),
               tolerance = 1e-12)
  expect_equal(curvature_refraction(0), 0)
})

# EN: The height difference from distance and zenith angle, including curvature and refraction, is checked against the explicit formula.
# ES: El desnivel a partir de la distancia y el ángulo cenital, con curvatura y refracción, se compara con la fórmula explícita.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("trig_leveling gives the height difference from zenith angle", {
  # S = 100 m, z = 80 deg, instrument 1.5 m, target 1.5 m, k = 0.13
  out <- trig_leveling(100, 80, hi = 1.5, ht = 1.5, digits = 9)
  expected <- 100 * cos(80 * pi / 180) +
    (1 - 0.13) * (100 * sin(80 * pi / 180))^2 / (2 * R_MEAN)
  expect_equal(out$height_difference, expected, tolerance = 1e-8)
  expect_equal(out$horizontal_distance, 100 * sin(80 * pi / 180), tolerance = 1e-8)
})

# EN: A zenith angle in gon (400 per circle) gives the same result as the same angle in degrees.
# ES: Un ángulo cenital en gon (400 por círculo) da el mismo resultado que el mismo ángulo en grados.
test_that("trig_leveling accepts gon and reproduces the degree result", {
  deg <- trig_leveling(100, 80, hi = 1.2, ht = 0.4, units = "deg", digits = 9)
  gon <- trig_leveling(100, 80 * 400 / 360, hi = 1.2, ht = 0.4, units = "gon", digits = 9)
  expect_equal(gon$height_difference, deg$height_difference, tolerance = 1e-8)
})

# EN: Orthometric height is the ellipsoidal height minus the geoid undulation: H = h - N.
# ES: La altura ortométrica es la altura elipsoidal menos la ondulación geoidal: H = h - N.
# Sources / Fuentes: https://www.oreilly.com/library/view/adjustment-computations-6th/9781119385981/
test_that("ortho_height subtracts the geoid undulation", {
  expect_equal(ortho_height(100, 30), 70)
})

# EN: The elevation factor R/(R+h) and the combined factor (scale times elevation) are checked against their formulas.
# ES: El factor de elevación R/(R+h) y el factor combinado (escala por elevación) se comparan con sus fórmulas.
# Sources / Fuentes: https://doi.org/10.1007/s00190-011-0445-3
test_that("elevation and combined factors", {
  expect_equal(elevation_factor(0), 1)
  expect_equal(elevation_factor(1000), R_MEAN / (R_MEAN + 1000), tolerance = 1e-12)
  expect_equal(combined_factor(height = 0, scale = 0.9996), 0.9996)
  expect_equal(grid_distance(1000, scale = 0.9996, height = 100),
               1000 * 0.9996 * R_MEAN / (R_MEAN + 100), tolerance = 1e-9)
})

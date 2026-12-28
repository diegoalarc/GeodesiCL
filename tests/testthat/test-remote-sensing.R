# ============================================================
# EN: Remote-sensing helpers on band values, with no imagery library: spectral indices (NDVI, SAVI, EVI, NDWI, MNDWI, NDBI), NDVI classes, k-means and nearest-centroid classification, accuracy with Cohen's kappa, and class areas. The functions work on numbers, so they can be used with any satellite product once the bands are extracted.
# ES: Funciones de teledetección sobre valores de bandas, sin biblioteca de imágenes: índices espectrales (NDVI, SAVI, EVI, NDWI, MNDWI, NDBI), clases de NDVI, clasificación por k-medias y por centroide más cercano, exactitud con el kappa de Cohen, y áreas por clase. Las funciones trabajan con números, así que sirven con cualquier producto satelital una vez extraídas las bandas.
# Sources / Fuentes:
#   https://ui.adsabs.harvard.edu/abs/1974NASSP.351..309R/abstract
#   https://doi.org/10.1016/0034-4257(88)90106-X
#   https://doi.org/10.1016/S0034-4257(02)00096-2
#   https://doi.org/10.1080/01431169608948714
#   https://doi.org/10.1080/01431160600589179
#   https://doi.org/10.1177/001316446002000104
# ============================================================

# EN: Each index is compared with its formula computed by hand: NDVI = (NIR - Red)/(NIR + Red) (Rouse et al. 1974); SAVI with L = 0.5 (Huete 1988); EVI with the MODIS coefficients 2.5, 6, 7.5 and 1 (Huete et al. 2002).
# ES: Cada índice se compara con su fórmula calculada a mano: NDVI = (IRC - Rojo)/(IRC + Rojo) (Rouse et al. 1974); SAVI con L = 0,5 (Huete 1988); EVI con los coeficientes de MODIS 2,5, 6, 7,5 y 1 (Huete et al. 2002).
# Sources / Fuentes: https://ui.adsabs.harvard.edu/abs/1974NASSP.351..309R/abstract ; https://doi.org/10.1016/0034-4257(88)90106-X ; https://doi.org/10.1016/S0034-4257(02)00096-2
test_that("NDVI, SAVI and EVI match hand calculations", {
  red <- c(400, 2500, 1200); nir <- c(4200, 3000, 300); blue <- c(300, 1800, 600)
  expect_equal(spectral_index("NDVI", red = red, nir = nir, scale = 10000),
               (nir - red) / (nir + red), tolerance = 1e-12)
  r <- red / 1e4; n <- nir / 1e4; b <- blue / 1e4
  expect_equal(spectral_index("SAVI", red = red, nir = nir, scale = 1e4),
               1.5 * (n - r) / (n + r + 0.5), tolerance = 1e-12)
  expect_equal(spectral_index("EVI", red = red, nir = nir, blue = blue, scale = 1e4),
               2.5 * (n - r) / (n + 6 * r - 7.5 * b + 1), tolerance = 1e-12)
})

# EN: NDWI uses green and NIR (McFeeters 1996); MNDWI uses green and shortwave infrared (Xu 2006); NDBI uses SWIR and NIR (Zha et al. 2003, verify the reference before publication). The test checks each band pair.
# ES: NDWI usa verde e IRC (McFeeters 1996); MNDWI usa verde e infrarrojo de onda corta (Xu 2006); NDBI usa SWIR e IRC (Zha et al. 2003, verificar la referencia antes de publicar). La prueba verifica cada par de bandas.
# Sources / Fuentes: https://doi.org/10.1080/01431169608948714 ; https://doi.org/10.1080/01431160600589179
test_that("water and built-up indices use the documented band pairs", {
  green <- c(0.08, 0.02); nir <- c(0.02, 0.30); swir <- c(0.01, 0.25)
  expect_equal(spectral_index("NDWI", green = green, nir = nir),
               (green - nir) / (green + nir))
  expect_equal(spectral_index("MNDWI", green = green, swir = swir),
               (green - swir) / (green + swir))
  expect_equal(spectral_index("NDBI", swir = swir, nir = nir),
               (swir - nir) / (swir + nir))
})

# EN: When the denominator is zero the index is NA, not infinity. A missing band is named in the error, and different lengths or a non-positive scale are refused.
# ES: Cuando el denominador es cero el índice es NA, no infinito. Una banda faltante se nombra en el error, y las longitudes distintas o una escala no positiva se rechazan.
test_that("zero denominators give NA and missing bands are reported", {
  expect_true(is.na(spectral_index("NDVI", red = 0, nir = 0)))
  expect_error(spectral_index("NDVI", red = 1), "needs the band 'nir'")
  expect_error(spectral_index("NDVI", red = 1:2, nir = 1), "same length")
  expect_error(spectral_index("NDVI", red = 1, nir = 2, scale = 0), "positive")
})

# EN: Index values are assigned to the classes by the thresholds in the function; five breaks are required.
# ES: Los valores del índice se asignan a las clases según los umbrales de la función; se requieren cinco cortes.
# Sources / Fuentes: https://ui.adsabs.harvard.edu/abs/1974NASSP.351..309R/abstract
test_that("NDVI classes follow the thresholds", {
  cl <- ndvi_classes(c(-0.3, 0.05, 0.35, 0.7))
  expect_equal(as.character(cl), c("water or snow/cloud", "bare soil or built-up",
                                   "sparse vegetation", "dense vegetation"))
  expect_error(ndvi_classes(1, breaks = c(0, 1)), "five")
})

# EN: Two well-separated synthetic groups of 20 pixels each must be recovered. The algorithm is Lloyd's iteration for k-means (Lloyd 1982, IEEE Transactions on Information Theory 28(2), verify before publication).
# ES: Se deben recuperar dos grupos sintéticos bien separados de 20 píxeles cada uno. El algoritmo es la iteración de Lloyd para k-medias (Lloyd 1982, IEEE Transactions on Information Theory 28(2), verificar antes de publicar).
test_that("k-means recovers two well-separated groups", {
  set.seed(10)
  px <- data.frame(Red = c(rnorm(20, 0.05, 0.01), rnorm(20, 0.3, 0.01)),
                   NIR = c(rnorm(20, 0.4, 0.01), rnorm(20, 0.2, 0.01)))
  cl <- classify_kmeans(px, k = 2)
  expect_equal(sort(as.integer(table(cl$class))), c(20, 20))
  expect_equal(length(unique(cl$class[1:20])), 1)
  expect_error(classify_kmeans(data.frame(a = c(1, NA))), "missing")
})

# EN: New pixels take the label of the nearest class mean computed from the training pixels.
# ES: Los píxeles nuevos toman la etiqueta de la media de clase más cercana calculada con los píxeles de entrenamiento.
test_that("nearest-centroid classifier labels new pixels", {
  train <- data.frame(Red = c(0.05, 0.06, 0.3, 0.32), NIR = c(0.4, 0.42, 0.2, 0.18))
  lab <- c("forest", "forest", "bare", "bare")
  pred <- classify_nearest(train, lab, data.frame(Red = c(0.07, 0.31), NIR = c(0.38, 0.22)))
  expect_equal(as.character(pred), c("forest", "bare"))
  one <- classify_nearest(train, lab, data.frame(Red = 0.07, NIR = 0.38))
  expect_equal(as.character(one), "forest")
  expect_error(classify_nearest(train, lab[1:2], train), "one value per training pixel")
})

# EN: In a 2 by 2 example, overall accuracy is 0.75 and Cohen's kappa is 0.5, from the confusion matrix. Kappa corrects agreement for chance agreement.
# ES: En un ejemplo de 2 por 2, la exactitud global es 0,75 y el kappa de Cohen es 0,5, a partir de la matriz de confusión. El kappa descuenta el acuerdo por azar.
# Sources / Fuentes: https://doi.org/10.1177/001316446002000104
test_that("accuracy and kappa are correct for a small example", {
  acc <- classification_accuracy(c("a", "a", "b", "b"), c("a", "b", "b", "b"))
  expect_equal(acc$overall, 0.75)
  expect_equal(acc$kappa, 0.5)
  expect_equal(sum(acc$confusion), 4)
})

# EN: Pixel counts become hectares using the pixel size: 10 m pixels are 0.01 ha each. Percentages must add up to 100.
# ES: El número de píxeles se convierte en hectáreas con el tamaño del píxel: píxeles de 10 m valen 0,01 ha cada uno. Los porcentajes deben sumar 100.
test_that("class areas in hectares", {
  a <- class_area_ha(c("water", "forest", "forest", "bare"), pixel_size = 10)
  expect_equal(a$area_ha[a$class == "forest"], 0.02)
  expect_equal(sum(a$percent), 100)
  expect_error(class_area_ha("a", pixel_size = -1), "positive")
})

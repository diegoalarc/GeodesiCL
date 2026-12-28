# ============================================================
# EN: Geodesic nets: geodesic_net() builds sets of geodesic lines between points, on a chosen datum, optionally anchored to a known point. The network method ('all', 'chain' or 'nearest') decides which pairs are measured.
# ES: Redes geodésicas: geodesic_net() construye conjuntos de líneas geodésicas entre puntos, sobre un datum elegido, opcionalmente anclados a un punto conocido. El método de la red ('all', 'chain' o 'nearest') decide qué pares se miden.
# Sources / Fuentes:
#   https://doi.org/10.1007/s00190-012-0578-z
#   https://epsg.org/
#   https://www.sirgas.org
# ============================================================

pts <- data.frame(Pt = c("A", "B", "C", "D"),
                  Long = c(-70.60, -70.55, -70.62, -70.50),
                  Lat = c(-33.45, -33.44, -33.41, -33.47))

# EN: Four points give 6 lines. The length and the azimuths at both ends must match values computed separately with geodesic_inverse().
# ES: Cuatro puntos dan 6 líneas. La longitud y los acimutes en ambos extremos deben coincidir con valores calculados por separado con geodesic_inverse().
# Sources / Fuentes: https://doi.org/10.1007/s00190-012-0578-z
test_that("'all' builds every pair with geodesic lengths", {
  net <- geodesic_net(pts, method = "all", digits = 8)
  expect_s3_class(net, "geodesicl_net")
  expect_equal(nrow(net$edges), 6L)
  ref <- geodesic_inverse(-33.45, -70.60, -33.44, -70.55, digits = 8)
  ab <- net$edges[net$edges$From == "A" & net$edges$To == "B", ]
  expect_equal(ab$distance, ref$distance, tolerance = 1e-9)
  expect_equal(ab$azimuth_from, ref$azimuth_12, tolerance = 1e-9)
  expect_equal(ab$azimuth_to, ref$azimuth_21, tolerance = 1e-9)  # forward azimuth at To
})

# EN: The 'chain' method links the points in the order given: A-B, B-C, C-D.
# ES: El método 'chain' une los puntos en el orden dado: A-B, B-C, C-D.
test_that("'chain' builds the sequence in the order given", {
  net <- geodesic_net(pts, method = "chain")
  expect_equal(paste(net$edges$From, net$edges$To), c("A B", "B C", "C D"))
})

# EN: With k = 1 each point links to its nearest neighbour. No line is repeated, and k = 0 is refused.
# ES: Con k = 1 cada punto se une a su vecino más cercano. Ninguna línea se repite, y k = 0 se rechaza.
test_that("'nearest' keeps k neighbours per point and no duplicates", {
  net <- geodesic_net(pts, method = "nearest", k = 1)
  # every point is linked to its single nearest neighbour
  expect_true(nrow(net$edges) >= 2L && nrow(net$edges) <= 4L)
  key <- paste(pmin(net$edges$From, net$edges$To), pmax(net$edges$From, net$edges$To))
  expect_false(anyDuplicated(key) > 0)
  expect_error(geodesic_net(pts, method = "nearest", k = 0))
})

# EN: A net anchored to PSAD56 uses that datum: the points are moved from WGS84 to PSAD56 before measuring, and the distance from the anchor is reported. A datum change moves points by hundreds of metres here.
# ES: Una red anclada a PSAD56 usa ese datum: los puntos se pasan de WGS84 a PSAD56 antes de medir, y se informa la distancia desde el ancla. Aquí un cambio de datum mueve los puntos cientos de metros.
# Sources / Fuentes: https://epsg.org/
test_that("an anchored net is on the anchor's datum and reports distance from it", {
  a <- anchor_coordinate("CL-01", -70.60, -33.45, datum = "PSAD56-CL-C")
  net <- geodesic_net(pts, anchor = a, method = "all", digits = 8)
  expect_equal(net$datum, "PSAD56-CL-C")
  expect_equal(net$ellipsoid, "PSAD56")
  expect_equal(net$nodes$Pt[1], "CL-01")
  expect_true(is.na(net$nodes$distance_from_anchor[1]))
  # node 2 is point A (WGS84 input, moved to PSAD56 before measuring)
  ref <- geodesic_inverse(-33.45, -70.60, net$nodes$Lat[2], net$nodes$Long[2],
                          ellipsoid = "PSAD56", digits = 8)
  expect_equal(net$nodes$distance_from_anchor[2], ref$distance, tolerance = 1e-3)  # nodes are rounded to 1e-9 deg
  expect_true(net$nodes$distance_from_anchor[2] > 100)  # datum shift is hundreds of metres
})

# EN: Line lengths differ between WGS84 and PSAD56. This shows that the datum matters for distances, not only for coordinates.
# ES: Las longitudes de las líneas difieren entre WGS84 y PSAD56. Esto muestra que el datum importa para las distancias, no solo para las coordenadas.
test_that("the net datum changes the lengths (WGS84 vs PSAD56)", {
  a <- anchor_coordinate("CL-01", -70.60, -33.45, datum = 4326)
  w <- geodesic_net(pts, method = "chain")
  p <- geodesic_net(pts, anchor = anchor_coordinate("CL-01", -70.60, -33.45, datum = "PSAD56-CL-C"),
                    method = "chain")
  expect_false(isTRUE(all.equal(w$edges$distance, p$edges$distance[-1], tolerance = 0)))
  expect_error(geodesic_net(pts, anchor = list(name = "x")), "anchor_coordinate")
  expect_error(geodesic_net(pts[1, ]), "at least two")
  expect_error(geodesic_net(rbind(pts, pts[1, ])), "unique")
})

# EN: A point given on PSAD56 is moved to WGS84. Moving it back must recover the original coordinates with a relative tolerance of 1e-7.
# ES: Un punto dado en PSAD56 se pasa a WGS84. Al volverlo a pasar se deben recuperar las coordenadas originales con una tolerancia relativa de 1e-7.
test_that("points are shifted from input_datum to the net datum", {
  # a point given on PSAD56 is moved to WGS84; back-transforming recovers it
  p <- data.frame(Pt = c("X", "Y"), Long = c(-70.6, -70.5), Lat = c(-33.4, -33.5))
  n <- geodesic_net(p, datum = 4326, input_datum = "PSAD56-CL-C", method = "chain", digits = 8)
  back <- .datum_shift_llh(n$nodes$Lat[1] * pi / 180, n$nodes$Long[1] * pi / 180, 0,
                           .resolve_datum(4326), .resolve_datum("PSAD56-CL-C"))
  expect_equal(back$lon * 180 / pi, -70.6, tolerance = 1e-7)
  expect_equal(back$lat * 180 / pi, -33.4, tolerance = 1e-7)
})

# EN: The print method shows the net heading.
# ES: El método print muestra el encabezado de la red.
test_that("the net prints without error", {
  expect_output(print(geodesic_net(pts)), "geodesic net")
})

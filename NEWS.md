# GeodesiCL 2.0.0

## Control networks and provider formats

* Tests: every test file has a bilingual (English and Spanish) explanation of the functions it checks, with sources. Loose relative tolerances on distances, Helmert shifts and UTM coordinates were tightened to absolute tolerances close to the measured accuracy (for example 1 mm for Vincenty distances, 1 micrometre for UTM coordinates).

* `control_network()` adjusts a geodetic control network by least squares (Gauss-Newton) in the Transverse Mercator plane. Geodesic distances and directions are reduced to the grid, with scale and convergence. It returns adjusted coordinates with standard deviations, residuals, the a posteriori variance factor `sigma0`, and a chi-square global test. It refuses networks that are not fixed (rank check) or without redundancy.
* `network_observations()` converts a `geodesic_net()` into observation rows for the adjustment.
* `read_control_points()` and `write_control_points()` read and write SINEX 2.02 station solutions (IGS, SIRGAS, IERS; ITRF X, Y, Z converted to GRS 80 geodetic coordinates), KML 2.2, GeoJSON (RFC 7946), CSV, Excel and GPX. `control_formats()` lists the formats, providers and their specifications.
* Synthetic test fixtures (`inst/extdata/sinex_sample.snx`, `control_sample.kml`, `control_sample.geojson`) are generated from known coordinates and labelled as synthetic. No live provider file was downloaded while building the package.
* Accuracy of the mid-line reduction (measured in the test suite, noise-free, against an independent geodesic solution): 0.04 mm at 5 km, 0.08 mm at 10 km, 0.2 mm at 20 km, 1.2 mm at 40 km. `control_network()` warns for lines longer than 20 km; use `reduction = "grid"` observations for those. Noise-free data give `sigma0` much smaller than 1 and fail the two-sided global test; this is expected.
* Documentation correction: `azimuth_21` returned by `geodesic_inverse()` and `geodesic_direct()` is the forward azimuth at point 2 (as in GeographicLib GeodSolve), not the back azimuth. The bearing from point 2 back to point 1 is `azimuth_21 + 180`.

## Geodesic nets, anchors and public data

* `geodesic_net()` builds networks of geodesic lines (`"all"`, `"nearest"` or `"chain"`) with lengths and azimuths on the ellipsoid of the net's datum.
* `anchor_coordinate()` stores a known point with its datum; `anchor_on_datum()` expresses it on another datum (UTM included). An anchor can be the fixed reference of a `geodesic_net()`.
* `fetch_usgs_earthquakes()` (USGS, public domain) and `fetch_wikidata_coordinates()` (Wikidata, CC0) read public coordinates; `file =` reads a saved copy. `cite_public_data()` gives the citation and `public_data_sources()` lists the licences.
* A small JSON reader (base R) parses these services.

## Datums (PSAD56 and SIRGAS)

* `LongLatToUTM()` and `UTMtoLongLat()` accept the datums `WGS84` (`4326`), `SIRGAS2000` (`4674`, GRS80, zero shift to WGS84 at the metre level), the generic `PSAD56` (EPSG:1201, International 1924 ellipsoid, 42 m accuracy) and the three regional PSAD56 sets for Chile: `PSAD56-CL-N` (north of 26° S), `PSAD56-CL-C` (26° S to 36° S) and `PSAD56-CL-S` (36° S to 43° 30' S), each about 17 m accurate. The regional set is chosen by name; it is not chosen automatically from latitude.
* Datum shifts use the 7-parameter Helmert transformation (position-vector convention, EPSG Guidance Note 7-2, method 9606), with an exact iterative inverse.
* `make_datum()` defines a user datum from an ellipsoid and Helmert parameters. `datum_info()` lists the built-in datums.
* Validated against PROJ 9.4: the Chilean PSAD56 sets agree to about 5 micrometres, the generic PSAD56 to 2 nanometres, and SIRGAS2000 (EPSG:31979) to about 0.1 mm.

## Earth radius option

* The Earth radius used by `geodis()`, `arch()`, `scalfactor()`, `elevation_factor()`, `combined_factor()`, `grid_distance()`, `curvature_refraction()` and `trig_leveling()` is read from `getOption("GeodesiCL.radius")` and defaults to 6371008.7714 m. The `radius` argument still overrides it per call.

## Breaking changes

* The package now uses **base R only**. `sp`, `rgdal`, `dplyr`, `readr`, `tibble`, `leaflet`, `leafpop`, `htmltools`, `mapview`, `profvis`, `magrittr`, `xml2`, `knitr`, `rvest` and `methods` are no longer used. Imports are `graphics` and `utils`.
* `LongLatToUTM()`, `UTMtoLongLat()` and `TO_TM()` are computed natively (Karney 2011 series). `LongLatToUTM()` takes `crs` (output datum) and `input_datum`; `UTMtoLongLat()` takes `crs` (input datum) and `output_datum`. The default is WGS84 (`4326`). Other codes raise an error unless they are a named datum (see below). The `ellipsoid` argument of these two functions was replaced by the datum system.
* Results are returned as base `data.frame`s instead of `tibble`s.
* `read_data()` returns numeric `East` and `North` columns (1.0.1 returned character values) and no longer prints.
* `PlotLongLat()` uses base graphics instead of a leaflet map. It returns the plotted points invisibly.
* The default mean Earth radius in `geodis()`, `arch()`, `scalfactor()`, `curvature_refraction()` and related functions is the IUGG mean radius 6371008.7714 m (was 6378000 m, the equatorial radius). It can be changed for a whole session with `options(GeodesiCL.radius = 6378000)` or for one call with the `radius` argument. Pass `radius = 6378000` to reproduce 1.0.1 results.
* `rSL()` keeps the 1.0.1 formulas for `r`, `S` and `L` pending confirmation from the authors (see the documentation).

## Bug fixes

* `sexagesimal()` and `radians()` gave wrong results for negative inputs and for some positive inputs. The sign of the first non-zero component is now applied to the whole angle. Example: `sexagesimal(-33, 38, 30.123456)` is now -33.641701 (1.0.1 gave -32.3583).
* `geodesic()` used `atan(y / x)`, which put points in the wrong quadrant for western longitudes (for example -109.4 gave 70.6). It now uses `atan2()`.
* `arch()` used a denominator 100 times too large, and its ppm column multiplied metres by 10^6 instead of giving the ratio to the chord. Example: for a 50 km chord the arc-chord difference is 0.1283 m, or 2.566 ppm.
* Seven rows of `Ellipsoids` had the semi-minor axis in the inverse flattening column (for example Clarke 1866, Plessis 1817, Walbeck, Modified Airy, New International 1967, Southeast Asia, sphere). They are recomputed from the semi-minor axis and checked against EPSG parameters. Clarke 1866 now has 1/f = 294.978698214 and e² = 0.00676865799729 (1.0.1 gave e² ≈ 3×10⁻⁷).
* `geodesic()` at the North Pole returned latitude -90, a NaN longitude and a height of about -6.4 million m in 1.0.1. It now returns latitude 90, longitude 0 and a height near 0 m.
* `rSL()` documentation: the row numbers in the table were mislabelled; WGS84 is row 47.
* The 1.0.1 tests compared functions with themselves and did not detect any of the errors above. The test suite has been rewritten to compare against published or independently computed reference values.

## New functions

* `read_points()` and `write_points()`: read CSV (including semicolon files with decimal commas), text, TSV, Excel `.xlsx` (parsed natively, no package needed) and GPX point files, returning standard columns. Column names are recognised in English and Spanish.
* `traverse_bowditch()`: Bowditch (compass rule) adjustment of a closed traverse, with misclosure and precision.
* `azimuth_to_bearing()` and `bearing_to_azimuth()`: quadrant bearings and azimuths.
* `spectral_index()`: NDVI, SAVI, EVI, NDWI, MNDWI and NDBI from band values (scaled reflectance supported).
* `ndvi_classes()`, `classify_kmeans()`, `classify_nearest()`, `classification_accuracy()` and `class_area_ha()`: basic land-cover classification and area statistics.
* A `CITATION` file, so `citation("GeodesiCL")` works.

* `ellipsoid_info()`: look up an ellipsoid by name, alias or row number.
* `dd_to_dms()`: decimal degrees to degrees, minutes and seconds.
* `geodesic_inverse()` and `geodesic_direct()`: Vincenty (1975) inverse and direct solutions on any ellipsoid in `Ellipsoids`.
* `helmert_transform()`: 7-parameter (position vector) datum transformation of geocentric coordinates, per EPSG Guidance Note 7-2.
* `elevation_factor()`, `combined_factor()`, `grid_distance()`: elevation and combined scale factors and reduction of ground distances to grid distances.
* `curvature_refraction()`, `trig_leveling()`, `ortho_height()`: levelling corrections and orthometric height.
* `inverse_plane()`, `forward_plane()`, `polygon_area()`: plane coordinate geometry (inverse, forward, shoelace area), in degrees or gon.
* UTM zone exceptions for Norway (zone 32) and Svalbard (zones 31, 33, 35, 37) are applied by `LongLatToUTM()`, as in the standard UTM definition.

## Performance

* Vectorised, base-R implementations. On 20,000 random points on this development machine, `geodesic()` took 0.051 s in 1.0.1 and 0.009 s in 2.0.0. `cartesian()` was already vectorised; its speed is similar (0.004 s and 0.003 s).

## Infrastructure

* Continuous integration with GitHub Actions (`R-CMD-check` on Windows, macOS and Linux) and a `pkgdown` website.
* Visitor counting with GoatCounter, added to the website header (see the README for setup).

# GeodesiCL 1.0.1

Initial release to CRAN (2021-05-25) with the following functions:

* arch()
* cartesian()
* E2()
* E3()
* Ellipsoids
* geodesic()
* LongLatToUTM()
* M()
* N()
* PlotLongLat()
* radians()
* rSL()
* scalfactor()
* sexagesimal() digits problem fixed
* Sin_1
* TO_TM()
* UTM_zone_hemisphere()
* UTMtoLongLat()

# [`GeodesiCL`](https://github.com/diegoalarc/GeodesiCL): A little journey into Geometric Geodesy

[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![R-CMD-check](https://github.com/diegoalarc/GeodesiCL/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/diegoalarc/GeodesiCL/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/diegoalarc/GeodesiCL/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/diegoalarc/GeodesiCL/actions/workflows/pkgdown.yaml)
[![Project Status: Active](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
![Visitors](https://MYCODE.goatcounter.com/counter/TOTAL.svg)

---

<img align="right" src="https://github.com/diegoalarc/GeodesiCL/blob/main/inst/figures/logo.png" width="170" height="190" />

## To begin with

This package was created to introduce topographical and related engineers to [Topography](https://en.wikipedia.org/wiki/Topography) and [Geodesy](https://en.wikipedia.org/wiki/Geodesy), as a basic introduction to [Geometric Geodesy](http://www.mygeodesy.id.au/documents/Geometric%20Geodesy%20A(2013).pdf), applying the necessary formulas.

It was created by Diego Alonso Alarcón Díaz and Karla Francisca Riquelme Carrillo, to help the new generation of professionals learn scientific software in R and to present free software.

Version 2.0.0 is a rewrite in **base R only**. It has no dependency on other CRAN packages (no `sp`, `rgdal`, `dplyr`, `leaflet` or GDAL), so it installs on Windows, macOS and Linux without system libraries. Functions keep their names and arguments where possible. Breaking changes are listed in [NEWS.md](NEWS.md).

---

## Installation

The package has no system dependencies. Install it from GitHub with:

```r
install.packages("remotes")
remotes::install_github("diegoalarc/GeodesiCL")
```

or with `devtools::install_github("diegoalarc/GeodesiCL")`.

Version 1.0.1 is on CRAN and can be installed with `install.packages("GeodesiCL")`. Version 2.0.0 is currently available from GitHub; the CRAN version will be updated once 2.0.0 is accepted.

---

## What the package covers

| Topic | Functions |
| :--- | :--- |
| Ellipsoids | `ellipsoid_info`, `E2`, `E3`, `M`, `N` |
| Angles | `sexagesimal`, `radians`, `dd_to_dms` |
| Coordinates | `cartesian` (geodetic to geocentric), `geodesic` (geocentric to geodetic), `helmert_transform` (7-parameter datum shift) |
| UTM / Transverse Mercator | `LongLatToUTM`, `UTMtoLongLat`, `TO_TM`, `UTM_zone_hemisphere`, `scalfactor`, `scale_factors` (`elevation_factor`, `combined_factor`, `grid_distance`) |
| Distances | `geodis`, `arch`, `rSL`, `geodesic_inverse`, `geodesic_direct` (Vincenty) |
| Levelling | `trig_leveling`, `curvature_refraction`, `ortho_height` |
| Plane geometry (COGO) | `inverse_plane`, `forward_plane`, `polygon_area` |
| Reading and writing data | `read_points` (CSV, TXT, TSV, Excel `.xlsx`, GPX), `write_points` (CSV), `read_data` |
| Traverses and bearings | `traverse_bowditch`, `azimuth_to_bearing`, `bearing_to_azimuth` |
| Satellite images and classification | `spectral_index` (NDVI, SAVI, EVI, NDWI, MNDWI, NDBI), `ndvi_classes`, `classify_kmeans`, `classify_nearest`, `classification_accuracy`, `class_area_ha` |
| Data and plots | `PlotLongLat`, datasets `Ellipsoids` and `Sin_1` |

Check out each example, since most functions work with a data frame that has a specific column order. For example:

```r
library(GeodesiCL)

# Degrees, minutes, seconds to decimal degrees (sign applies to the whole angle)
sexagesimal(-33, 38, 30.123456)          # -33.6417

# Geographic (WGS84) to UTM
LongLatToUTM(data.frame(Pt = "St1", Long = -71.312457, Lat = -33.6417))

# Vincenty inverse problem on WGS84
geodesic_inverse(-33.6417, -71.312457, -27.1, -109.4)

# Read the help for any function
?trig_leveling
example(LongLatToUTM)
```

---

## Reading your data

`read_points()` reads the point files most often used in surveying and GIS and returns the same standard columns for all of them: `Pt`, then `East`/`North` or `Long`/`Lat`, and `h` when a height is present. Column names are recognised in English and Spanish (`Este`, `Norte`, `Altura`, `Punto`, ...).

| Format | Extension | Notes |
| :--- | :--- | :--- |
| Comma-separated | `.csv` | Semicolon files with decimal commas (common in Chile and Europe) are detected. |
| Text / tab | `.txt`, `.dat`, `.tsv` | Tab or whitespace separated. |
| Excel | `.xlsx` | Read natively (the workbook is unzipped and parsed in base R). Choose the sheet with `sheet = 2`. |
| GPS Exchange | `.gpx` | Waypoints, or track points if the file has no waypoints. |

```r
pts <- read_points("campo.xlsx", sheet = 1)
write_points(pts, "campo_limpio.csv")   # write CSV, which Excel opens directly
```

Not yet supported: `.xls` (the older binary Excel format), GeoTIFF and shapefile. For these, export to CSV from QGIS, Excel or another GIS first.

## Traverses and bearings

```r
legs <- data.frame(Pt = c("B", "C", "D", "A"),
                   Azimuth = c(90, 180, 270, 0.5),   # degrees clockwise from north
                   Distance = c(100, 100, 100, 100))
adj <- traverse_bowditch(legs, x0 = 1000, y0 = 2000)
attr(adj, "misclosure"); attr(adj, "precision")       # misclosure and 1:n precision
azimuth_to_bearing(45.5)                             # "N 45°30'00\" E"
bearing_to_azimuth("S 10 15 20 W")                   # 190.2556
```

## Satellite images and basic AI

The package does not read satellite image files itself, to keep it free of imagery libraries. Instead, it works on **band values**, which you can export from any GIS (for example QGIS or Google Earth Engine) as a CSV with one row per pixel. Sentinel-2 and Landsat surface reflectance is usually stored scaled by 10000, so use `scale = 10000`.

```r
# Sentinel-2 bands for a few pixels (reflectance x 10000)
px <- read_points("pixeles_s2.csv")  # or any CSV with the band columns
ndvi <- spectral_index("NDVI", red = px$B04, nir = px$B08, scale = 10000)
ndvi_classes(ndvi)                  # water, bare soil, sparse or dense vegetation

# Unsupervised: group pixels with similar spectra (k-means)
bands <- data.frame(B04 = px$B04, B08 = px$B08, B11 = px$B11)
groups <- classify_kmeans(bands, k = 4)$class

# Supervised: classify with training pixels you have labelled
train <- data.frame(B04 = c(400, 2500), B08 = c(4200, 3000), B11 = c(1500, 2600))  # same bands as `bands`
pred <- classify_nearest(train, c("forest", "bare"), bands)

# Area of each class in hectares (10 m pixels)
class_area_ha(ndvi_classes(ndvi), pixel_size = 10)
```

What is included, and what is not:

* **Included:** six spectral indices with the formulas and references in the help pages, NDVI thresholds, k-means clustering, a nearest-centroid classifier, accuracy and Cohen's kappa, and class areas.
* **Not included:** deep learning models, automatic cloud masking, satellite image downloads, and reading raster files directly. The classifiers are simple and useful as baselines. For high-accuracy land-cover maps, use a dedicated remote-sensing workflow and validate against field data.

---

## Datums and the Earth radius

UTM coordinates depend on the datum (the reference ellipsoid and its shift to WGS84). Choose it with `crs` (output) or `input_datum` (input) in `LongLatToUTM()`, and with `crs` (input) or `output_datum` in `UTMtoLongLat()`:

```r
library(GeodesiCL)
datum_info()    # built-in datums

# Chile: the PSAD56 set for your latitude band (zone 19 south)
LongLatToUTM(data.frame(Pt = "Santiago", Long = -70.6483, Lat = -33.4489),
             crs = "PSAD56-CL-C")

# SIRGAS 2000 (the current Chilean system) and generic PSAD56
LongLatToUTM(data.frame(Pt = "Santiago", Long = -70.6483, Lat = -33.4489),
             crs = "SIRGAS2000")

# Your own datum (Helmert parameters in metres, arc-seconds and ppm)
mine <- make_datum("My datum", ellipsoid = "WGS84", dX = 10.5, dY = -20.25, dZ = 7.75)
LongLatToUTM(data.frame(Pt = "Santiago", Long = -70.6483, Lat = -33.4489), crs = mine)
```

The Chilean PSAD56 sets are chosen by name, not automatically from latitude; the PROJ/EPSG generic `PSAD56` is about 42 m accurate, the regional sets about 17 m. SIRGAS 2000 is the same as WGS84 to about a metre.

The Earth radius used by the reductions and levelling functions defaults to the IUGG mean radius, 6371008.7714 m. To change it for a session, `options(GeodesiCL.radius = 6378137)`; for one call, use the `radius` argument.

## Geodesic nets, anchored coordinates and public data

A **geodesic net** is a set of shortest lines on the ellipsoid between points, with their lengths and azimuths. An **anchor** is a known point stored with its datum, so the net can be measured on the datum the control was published on:

```r
pts <- data.frame(Pt = c("A", "B", "C"),
                  Long = c(-70.60, -70.55, -70.62),
                  Lat = c(-33.45, -33.44, -33.41))
geodesic_net(pts, method = "all")        # every pair; also "nearest" and "chain"

a <- anchor_coordinate("CL-01", Long = -70.60, Lat = -33.45, datum = "PSAD56-CL-C")
anchor_on_datum(a, "SIRGAS2000")          # the same point on another datum
geodesic_net(pts, anchor = a, method = "nearest", k = 2)
```

For academic work, GeodesiCL reads two public coordinate services. Both store the source, licence and date, and `cite_public_data()` writes the citation:

```r
eq <- fetch_usgs_earthquakes("2024-01-01", "2024-02-01", minmagnitude = 5)   # USGS, public domain
cities <- fetch_wikidata_coordinates("SELECT ?item ?coord WHERE { ?item wdt:P625 ?coord } LIMIT 20")  # Wikidata, CC0
cite_public_data(eq)
public_data_sources()
```

Use `file =` to read a file you saved earlier; this makes the analysis reproducible and works offline.

## Control networks and provider formats

`control_network()` adjusts a control network by least squares. Geodesic distances and directions between stations (for example from `geodesic_net()`) are reduced to the Transverse Mercator plane, and two or more stations are held fixed:

```r
cs <- network_observations(geodesic_net(pts, method = "all", digits = 10))
r <- control_network(pts, cs, fixed = c("A", "B"))
r                         # adjusted coordinates, sigma0 and the global test
r$residuals
```

Geodesic lines are reduced with the mid-line method. Measured against an independent geodesic solution, the error is 0.04 mm at 5 km, 0.2 mm at 20 km and 1.2 mm at 40 km, so a warning is given for lines longer than 20 km; use `reduction = "grid"` observations for those.

Control points are read and written in the formats that providers and GIS tools use:

```r
read_control_points("sinex_file.snx")     # IGS / SIRGAS station solutions (ITRF XYZ -> GRS 80)
read_control_points("points.kml")         # Google Earth, OGC KML 2.2
write_control_points(pts, "points.geojson")   # RFC 7946, WGS 84
control_formats()                         # formats, providers and their specifications
```

Test files are in `inst/extdata`. They are **synthetic**, generated from known coordinates. Real open data can be downloaded from the sources listed in `control_formats()`: SIRGAS weekly SINEX files, IGS station SINEX files (CDDIS) and the DGFI-TUM SIR11P01 solution (PANGAEA, doi:10.1594/PANGAEA.835099; cite it when used). These sites were not reachable from the build environment, so no live download was tested.

## Tests explained and sources / Pruebas explicadas y fuentes

Every test file in `tests/testthat/` starts with a bilingual note (English and Spanish) that explains the functions it checks and links to their sources, and each test has its own two-line note. Read them to learn what each function does and why the check matters: start with `test-datums.R`, `test-tm.R` and `test-control.R`.

Cada archivo de pruebas en `tests/testthat/` empieza con una nota bilingüe (inglés y español) que explica las funciones que verifica y enlaza sus fuentes, y cada prueba tiene su propia nota de dos líneas. Léalas para entender qué hace cada función y por qué importa cada comprobación: empiece por `test-datums.R`, `test-tm.R` y `test-control.R`.

## Citing GeodesiCL

If you use GeodesiCL in academic work, please cite it. In R, run:

```r
citation("GeodesiCL")
```

This gives the BibTeX entry and the plain-text reference. Please also cite the methods you rely on; the help page of each function lists its references.

---

## What changed in 2.0.0

* **Native R only.** `sp`, `rgdal`, `dplyr`, `readr`, `tibble`, `leaflet`, `leafpop`, `htmltools`, `mapview`, `profvis`, `magrittr`, `xml2`, `knitr`, `rvest` and `methods` have been removed. Only the base packages `graphics` and `utils` are imported.
* **Correct results.** Several formulas in 1.0.1 were wrong for some inputs (see [NEWS.md](NEWS.md)): negative degrees-minutes-seconds, `geodesic()` in the western hemisphere, `arch()` and the ellipsoid data for seven rows.
* **New functions** for topography: geodesic inverse and direct problems (Vincenty), Helmert datum transformation, trigonometric levelling, curvature and refraction, elevation and combined scale factors, plane COGO functions and polygon area.
* **Real tests.** The 1.0.1 tests compared each function with itself. The new tests check against published reference values (see below).

### Validation

The numerical results were checked against independent implementations before release:

* UTM easting, northing, grid convergence and scale for 610 points, against GeographicLib (`GeoConvert`): agreement to about 10⁻⁸ m, with identical zones and hemispheres. This includes the Norway (zone 32) and Svalbard zone exceptions.
* Geocentric coordinates and their inverse, against PROJ (`cs2cs`): agreement to about 10⁻⁹ m.
* Vincenty inverse and direct problems, against GeodSolve: agreement to about 0.5 mm (Vincenty's stated accuracy) and 10⁻⁴ arc-seconds.
* Helmert 7-parameter transformation, against PROJ (`helmert`): agreement to 10⁻⁴ m.

---

## Ellipsoids

The reference ellipsoids in [`Ellipsoids`](https://diegoalarc.github.io/GeodesiCL/reference/Ellipsoids.html) are listed below. Seven rows of the 1.0.1 dataset had the semi-minor axis in the inverse flattening column, so the 1/f values were wrong. They are now computed from the semi-minor axis and checked against the EPSG parameter values (for example, WGS84 1/f = 298.257223563 and Clarke 1866 1/f = 294.978698214).

|`Number`|`Description`|`Ellipsoids`|`a` (m)|`1/f`|
| :------: | :----------------: | :----------------: | :---------: | :-----------: |
|1|Provisional Southamerican 56|PSAD56|6378388|297|
|2|South American Datum 69|SAD69|6378160|298.25|
|3|MERIT 1983|MERIT|6378137|298.257|
|4|Soviet Geodetic System 85|SGS85|6378136|298.257|
|5|GRS 1980(IUGG, 1980)|GRS80|6378137|298.257222101|
|6|IAU 1976|IAU76|6378140|298.257|
|7|Airy 1830|airy|6377563|299.3249646|
|8|Appl. Physics. 1965|APL4.9|6378137|298.25|
|9|Naval Weapons Lab., 1965|NWL9D|6378145|298.25|
|10|Modified Airy|mod_airy|6377340|299.324937365|
|11|Andrae 1876 (Den., Iclnd.)|andrae|6377104|300|
|12|Andrae 1876 (Denmark, Iceland)|danish|6377019|300|
|13|Australian Natl & S. Amer. 1969|aust_SA|6378160|298.25|
|14|GRS 67(IUGG 1967)|GRS67|6378160|298.247167427|
|15|GSK-2011|GSK2011|6378136|298.2564151|
|16|Bessel 1841|bessel|6377397|299.1528128|
|17|Bessel 1841 (Namibia)|bess_nam|6377484|299.1528128|
|18|Clarke 1866|clrk66|6378206|294.978698214|
|19|Clarke 1880 mod.|clrk80|6378249|293.4663|
|20|Clarke 1880 (IGN).|clrk80ign|6378249|293.466021294|
|21|Comm. des Poids et Mesures 1799|CPM|6375739|334.29|
|22|Delambre 1810 (Belgium)|delmbr|6376428|311.5|
|23|Engelis 1985|engelis|6378136|298.2566|
|24|Everest 1830|evrst30|6377276|300.8017|
|25|Everest 1948|evrst48|6377304|300.8017|
|26|Everest 1956|evrst56|6377301|300.8017|
|27|Everest 1969|evrst69|6377296|300.8017|
|28|Everest (Sabah & Sarawak)|evrstSS|6377299|300.8017|
|29|Fischer (Mercury Datum) 1960|fschr60|6378166|298.3|
|30|Modified Fischer 1960|fschr60m|6378155|298.3|
|31|Fischer 1968|fschr68|6378150|298.3|
|32|Helmert 1906|helmert|6378200|298.3|
|33|Hough|hough|6378270|297|
|34|International 1909 (Hayford)|intl|6378388|297|
|35|Krassovsky, 1942|krass|6378245|298.3|
|36|Kaula 1961|kaula|6378163|298.24|
|37|Lerch 1979|lerch|6378139|298.257|
|38|Maupertius 1738|mprts|6397300|191|
|39|New International 1967|new_intl|6378158|298.24961539|
|40|Plessis 1817 (France)|plessis|6376523|308.640997096|
|41|PZ-90|PZ90|6378136|298.25784|
|42|Southeast Asia|SEasia|6378155|298.300000241|
|43|Walbeck|walbeck|6376896|302.780000182|
|44|WGS 60|WGS60|6378165|298.3|
|45|WGS 66|WGS66|6378145|298.25|
|46|WGS 72|WGS72|6378135|298.26|
|47|WGS 84|WGS84|6378137|298.257223563|
|48|Normal Sphere (r=6370997)|sphere|6370997|a = b (sphere)|

---

## Visitor counter (GoatCounter)

The documentation site counts visits with [GoatCounter](https://www.goatcounter.com/), which is open-source and states that it does not track personal data. The snippet is in `_pkgdown.yml`, and the badge above reads the site-wide total. To enable it:

1. Create an account at [goatcounter.com](https://www.goatcounter.com/) and choose a site code (for example `geodesicl`).
2. In the GoatCounter settings, turn on **Allow adding visitor counts on your website**.
3. Replace `MYCODE` with your site code in `_pkgdown.yml` (the `in_header` block) and in the badge link at the top of this README.
4. Re-run the `pkgdown` workflow (or push to `main`).

The counter image uses the form `https://<code>.goatcounter.com/counter/TOTAL.svg` (see [GoatCounter's visitor counter help](https://www.goatcounter.com/help/visitor-counter)). GitHub's own repository **Insights > Traffic** page also shows views and clones for the last 14 days, and needs no setup.

---

## Interesting fact

The name of the package comes from *geodesia*, the Spanish word for geodesy. "CL" stands for Chile, the country of the authors, and the name is spelled *GeodesiCL* rather than *GeodesiA* as it would be in Spanish (lol).

---

## Contributing

We hope you enjoy the package and give us your feedback to make it better, easier and more accurate. Open an issue to start a discussion: [Issues](https://github.com/diegoalarc/GeodesiCL/issues).

---

## License

GNU General Public License v3.0 (GPL-3). Copyright (C) the authors. The package may be used and modified under the terms of that license.

---

## References

* Karney, C. F. F. (2011). Transverse Mercator with an accuracy of a few nanometers. *J. Geodesy* 85(8): 475–485. doi:[10.1007/s00190-011-0445-3](https://doi.org/10.1007/s00190-011-0445-3)
* Vincenty, T. (1975). Direct and inverse solutions of geodesics on the ellipsoid with application of nested equations. *Survey Review* 23(176): 88–93.
* Bowring, B. R. (1976). Transformation from spatial to geographical coordinates. *Survey Review* 23(181): 323–327.
* OGP (2012). *EPSG Guidance Note 7-2: Coordinate Conversions and Transformations including Formulas*.
* Snyder, J. P. (1987). *Map Projections: A Working Manual*. USGS Professional Paper 1395.
* Baselga, S., García-Asenjo, L. & Garrigues, P. (2014). Practical formulas for the refraction coefficient. *Journal of Surveying Engineering* 140(2): 06014001. doi:[10.1061/(ASCE)SU.1943-5428.0000124](https://doi.org/10.1061/(ASCE)SU.1943-5428.0000124)

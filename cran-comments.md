## Test environments

* Local: Debian Linux, R 4.3.3, `R CMD check --as-cran` (no network access in the check environment).
* To be run before submission: win-builder (R-devel) and R-hub (Windows, macOS, Linux). Their results are not included here.

## R CMD check results

0 errors | 0 warnings | 2 NOTEs (both from the check environment, not the package):

* "unable to verify current time": the check machine could not reach a time server.
* CRAN incoming and URL checks could not reach CRAN or the package URLs (HTTP 403 from the proxy).

## Notes for the reviewer

* This is an update of a package already on CRAN (1.0.1, 2021-05-25). Version 2.0.0 has breaking changes, listed in NEWS.md. The main ones are: the removal of the `sp`, `rgdal`, `dplyr`, `tibble`, `leaflet` and related dependencies; the native UTM implementation, which supports `crs = 4326` only; and the default mean Earth radius.
* The test suite (`tests/testthat/`) checks against external reference values (GeographicLib, PROJ, GeodSolve), and runs in a few seconds.

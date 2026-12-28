#' Read point coordinates from a CSV file.
#'
#' Reads a comma-separated file with the columns `Pt`, `East` and `North`, for
#' example the file shipped in `inst/extdata/test.csv`. The coordinates are
#' returned as numbers (in earlier versions they were returned as text).
#'
#' @param x Path to the CSV file.
#' @param digits Number of digits to [round()] the coordinates to. DEFAULT: 4
#'
#' @return A data frame with columns `Pt` (character), `East` and `North`
#'   (numeric).
#' @export
#' @examples
#' csv <- system.file("extdata", "test.csv", package = "GeodesiCL")
#' read_data(csv)
read_data <- function(x, digits = 4) {
  .check_digits(digits)
  values <- utils::read.csv(x, stringsAsFactors = FALSE)
  needed <- c("Pt", "East", "North")
  missing_cols <- setdiff(needed, names(values))
  if (length(missing_cols) > 0L) {
    stop("The file must have the columns Pt, East and North; missing: ",
         paste(missing_cols, collapse = ", "), call. = FALSE)
  }
  data.frame(
    Pt = as.character(values$Pt),
    East = round(as.numeric(values$East), digits),
    North = round(as.numeric(values$North), digits),
    stringsAsFactors = FALSE
  )
}

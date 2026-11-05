## Unit tests for dataframe2string(), from the statements of SPEC.md.

test_that("the SPEC.md examples hold", {
  expect_identical(
    dataframe2string(data.frame(a = 1:2, b = c("x", "y"))),
    " ab\n11x\n22y"
  )
  expect_identical(
    dataframe2string(data.frame(abcd = c("a", "ab", "abc"), z = 1:3),
                     addRowNames = FALSE),
    "abcdz\n a  1\n ab 2\nabc 3"
  )
})

test_that("a data frame without columns gives the fixed sentence", {
  expect_identical(dataframe2string(data.frame()),
                   "data frame with 0 columns and 0 rows")
  expect_identical(dataframe2string(data.frame(row.names = 1L)),
                   "data frame with 0 columns and 1 row")
  expect_identical(dataframe2string(data.frame(row.names = 1:3)),
                   "data frame with 0 columns and 3 rows")
})

test_that("columns without rows give the zero-row sentence", {
  expect_identical(dataframe2string(data.frame(a = integer(0))),
                   "<0 rows> (or 0-length row names)")
  expect_identical(
    dataframe2string(data.frame(a = integer(0), b = character(0)),
                     addRowNames = FALSE),
    "<0 rows> (or 0-length row names)"
  )
})

test_that("one column without row names is joined into one line", {
  expect_identical(dataframe2string(data.frame(a = 1:3),
                                    addRowNames = FALSE),
                   "a123")
  expect_identical(dataframe2string(data.frame(a = 1:3)),
                   " a\n11\n22\n33")
})

test_that("only a single TRUE shows the row names", {
  df <- data.frame(abcd = c("a", "ab", "abc"), z = 1:3)
  without <- "abcdz\n a  1\n ab 2\nabc 3"
  for (value in list(FALSE, NA, c(TRUE, TRUE), "yes", 1L)) {
    expect_identical(dataframe2string(df, addRowNames = value), without)
  }
})

test_that("text row names form a first column with an empty header", {
  df <- data.frame(v = 1:2, row.names = c("first", "b"))
  expect_identical(dataframe2string(df), "     v\nfirst1\n  b  2")
})

test_that("extra arguments change nothing", {
  df <- data.frame(a = 1:2, b = c("x", "y"))
  expect_identical(dataframe2string(df, 5L, foo = "bar"),
                   dataframe2string(df))
})

test_that("digits is passed to the formatting", {
  expect_identical(
    dataframe2string(data.frame(x = pi), digits = 3L, addRowNames = FALSE),
    " x  3.14"
  )
})

test_that("wide characters can exceed their column and get no padding", {
  df <- data.frame(x = c("été", "日本", "a"), y = 1:3)
  expect_identical(dataframe2string(df, addRowNames = FALSE),
                   " x y\nété1\n日本2\n a 3")
})

test_that("a missing date is written NA, unpadded and not counted", {
  df <- data.frame(d = as.Date(c("2020-01-01", NA)), n = 1:2)
  expect_identical(dataframe2string(df, addRowNames = FALSE),
                   "    d     n\n2020-01-011\nNA2")
})

test_that("another class before data.frame does not change the text", {
  df <- data.frame(a = 1:2, b = c("x", "y"))
  classed <- structure(df, class = c("myTable", "data.frame"))
  expect_identical(dataframe2string(classed), dataframe2string(df))
})

test_that("a matrix column becomes several columns", {
  df <- data.frame(id = 1:2)
  df$mat <- matrix(1:4, nrow = 2L)
  expect_identical(dataframe2string(df, addRowNames = FALSE),
                   "idmat.1mat.2\n1   1    3  \n2   2    4  ")
})

test_that("the result is one unnamed string and nothing is printed", {
  df <- data.frame(a = 1:2, b = c("x", "y"))
  expect_silent(result <- dataframe2string(df))
  expect_type(result, "character")
  expect_length(result, 1L)
  expect_null(names(result))
})

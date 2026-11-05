## Tests for the helper .padCells(cells, width), which centres each cell in
## a column of the given width (extra space on the right), leaves cells as
## wide as the column or wider unchanged, and writes missing cells as "NA".

test_that("a cell two short gets one space on each side", {
  expect_identical(.padCells("a", 3L), " a ")
})

test_that("an odd shortfall puts the extra space on the right", {
  expect_identical(.padCells("ab", 3L), "ab ")
  expect_identical(.padCells("a", 4L), " a  ")
})

test_that("cells as wide as the column or wider are unchanged", {
  expect_identical(.padCells("abc", 3L), "abc")
  expect_identical(.padCells("abcd", 2L), "abcd")
})

test_that("padding measures display width, so wide characters count", {
  expect_identical(.padCells("日本", 3L), "日本")
  expect_identical(.padCells("été", 5L), " été ")
})

test_that("missing cells become NA text, unpadded", {
  expect_identical(.padCells(NA_character_, 6L), "NA")
  expect_identical(.padCells(c("a", NA), 3L), c(" a ", "NA"))
})

test_that("an empty cell is padded to the full width", {
  expect_identical(.padCells("", 2L), "  ")
})

test_that("vectors are handled cell by cell and empty input stays empty", {
  expect_identical(.padCells(c("a", "bb", "ccc"), 3L),
                   c(" a ", "bb ", "ccc"))
  expect_identical(.padCells(character(0), 3L), character(0))
})

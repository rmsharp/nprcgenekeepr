## Own tests for kinship() (SPEC.md): its examples, checks and output forms.

fam <- list(
  id = c("P1", "P2", "A", "B", "C"),
  fatherId = c(NA, NA, "P1", "P1", "P1"),
  motherId = c(NA, NA, "P2", "P2", "P2"),
  pdepth = c(0L, 0L, 1L, 1L, 1L)
)
callFam <- function(...) do.call(kinship, c(fam, list(...)))
famNames <- list(fam$id, fam$id)

test_that("the autosome example gives its kinships", {
  k <- callFam()
  want <- matrix(c(0.5, 0, 0.25, 0.25, 0.25,
                   0, 0.5, 0.25, 0.25, 0.25,
                   0.25, 0.25, 0.5, 0.25, 0.25,
                   0.25, 0.25, 0.25, 0.5, 0.25,
                   0.25, 0.25, 0.25, 0.25, 0.5), 5L, 5L,
                 dimnames = famNames)
  expect_identical(k, want)
})

test_that("chained MZ twins are made identical; other codes change nothing", {
  twins <- data.frame(id1 = c("A", "B"), id2 = c("B", "C"),
                      code = c("MZ twin", "MZ twin"))
  k <- callFam(twinRelations = twins)
  expect_identical(unname(k[3:5, 3:5]), matrix(0.5, 3L, 3L))
  expect_identical(k[1:2, 3:5], callFam()[1:2, 3:5])
  dz <- twins
  dz$code <- "DZ twin"
  expect_identical(callFam(twinRelations = dz), callFam())
  expect_identical(callFam(twinRelations = twins[0L, ]), callFam())
  fac <- as.data.frame(lapply(twins, factor))
  expect_identical(callFam(twinRelations = fac), k)
})

test_that("the X example gives its kinships", {
  k <- kinship(c("M", "F", "S", "D"), c(NA, NA, "M", "M"),
               c(NA, NA, "F", "F"), c(0L, 0L, 1L, 1L), chrtype = "X",
               sex = unname(sexCodes[c("male", "female", "male", "female")]))
  expect_identical(k["S", "F"], 0.5)
  expect_identical(k["S", "M"], 0)
  expect_identical(k["S", "S"], 1)
  expect_identical(k["D", "M"], 0.5)
  expect_identical(k["D", "F"], 0.25)
  expect_identical(k["D", "D"], 0.5)
  expect_identical(k["S", "D"], 0.25)
  expect_identical(k["M", "M"], 1)
})

test_that("on X an unknown sex gives NA, reaching a son through u", {
  sex <- c(NA, sexCodes[["male"]])
  k <- kinship(c("D", "S"), c(NA, NA), c(NA, "D"), c(0L, 1L),
               chrtype = "x", sex = sex)
  expect_true(is.na(k["D", "D"]))
  expect_identical(k["S", "S"], 1)
  # D is never processed, so only its diagonal is NA; S takes K(D, D).
  expect_true(is.na(k["S", "D"]))
  k0 <- kinship(c("D", "S"), c(NA, NA), c(NA, NA), c(0L, 0L),
                chrtype = "x", sex = sex)
  expect_true(all(is.na(k0[1L, ])))
})

test_that("the rounds follow 1:max(pdepth)", {
  # All generation 0: round 1 then round 0 run, so children see parents.
  k <- do.call(kinship, replace(fam, "pdepth", list(rep(0L, 5L))))
  expect_identical(k, callFam())
  # Generation 0 animals with max 1 are never processed.
  k <- do.call(kinship, replace(fam, "pdepth", list(c(0L, 0L, 0L, 1L, 1L))))
  expect_identical(k["A", "P1"], 0)
  # Text generation numbers.
  k <- do.call(kinship, replace(fam, "pdepth", list(as.character(fam$pdepth))))
  expect_identical(k, callFam())
})

test_that("a missing id is the parent named as missing", {
  k <- kinship(c(NA, "B"), c("y", NA), c("x", "x"), c(0L, 1L))
  expect_identical(unname(k[2L, 1L]), 0.25)
})

test_that("row and column names follow dimnames<-", {
  k <- kinship(factor(c("a", "b")), c(NA, NA), c(NA, NA), c(0L, 0L))
  expect_identical(dimnames(k), list(c("a", "b"), c("a", "b")))
  k <- kinship(c(10, 20), c(NA, NA), c(NA, NA), c(0L, 0L))
  expect_identical(dimnames(k), list(c("10", "20"), c("10", "20")))
  expect_identical(names(attributes(k)), c("dim", "dimnames"))
})

test_that("sparse gives a ddiMatrix only when nothing is off the diagonal", {
  d <- kinship(c("a", "b"), c(NA, NA), c(NA, NA), c(0L, 0L), sparse = TRUE)
  expect_s4_class(d, "ddiMatrix")
  expect_identical(d@diag, "N")
  expect_identical(d@x, c(0.5, 0.5))
  m <- kinship(c("a", "b"), c(NA, NA), c(NA, NA), c(0L, 0L), sparse = TRUE,
               chrtype = "x", sex = unname(sexCodes[c("male", "male")]))
  expect_s4_class(m, "ddiMatrix")
  expect_identical(m@x, c(1, 1))
  s <- callFam(sparse = TRUE)
  expect_s4_class(s, "dgCMatrix")
  expect_identical(as.matrix(s), callFam())
  expect_identical(s@factors, list())
  # P1 and P2 hold a 0 between them, which is not stored.
  expect_identical(length(s@x), 23L)
})

test_that("the checks stop in order with their messages", {
  expect_error(callFam(sparse = NA), "^sparse must be TRUE or FALSE$")
  expect_error(kinship(character(0L), character(0L), character(0L),
                       integer(0L)), "^id must hold at least one animal$")
  expect_error(do.call(kinship, replace(fam, "pdepth", list(NULL))),
               "^pdepth must be a vector of generation numbers$")
  expect_error(do.call(kinship, replace(fam, "pdepth", list(1:4))),
               "^fatherId, motherId and pdepth must each be as long as id$")
  expect_error(do.call(kinship, replace(fam, "pdepth",
                                        list(c(0L, NA, 1L, 1L, 1L)))),
               "^pdepth must not be missing for any animal$")
  expect_error(do.call(kinship, replace(fam, "id",
                                        list(c(NA, NA, "A", "B", "C")))),
               "^All id values must be unique$")
  expect_error(callFam(chrtype = "y"), "should be one of")
  expect_error(callFam(chrtype = "x"), "^invalid sex vector$")
  expect_error(callFam(chrtype = "x", sex = "M"), "^invalid sex vector$")
  twins <- data.frame(id1 = "A", id2 = "Z", code = "MZ twin")
  expect_error(callFam(twinRelations = twins), mzTwinIdsAbsentMessage,
               fixed = TRUE)
  twins$code <- "DZ twin"
  expect_silent(callFam(twinRelations = twins))
})

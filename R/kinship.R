## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Generate a kinship matrix
#'
#' The function previously had an internal call to the kindepth function in
#' order to provide the parameter pdepth (the generation number). This version
#' requires the generation number to be calculated elsewhere and passed into
#' the function.
#'
#' The rows (cols) of founders are just 0.5 * identity matrix, no further
#'    processing is needed for them.
#' Parents must be processed before their children, and then a child's
#'    kinship is just the average of the kinship values for his or her
#'    parents.
#'
#' @details The code for the kinship function was written by Terry Therneau
#' at the Mayo clinic and taken from his website. This function is part of a
#' package written in S (and later ported to R) for calculating kinship and
#' other statistics.
#'
#' @param id character vector of IDs for a set of animals.
#' @param father.id character vector or NA for the IDs of the sires for the set
#' of animals.
#' @param mother.id character vector or NA for the IDs of the dams for the set
#' of animals.
#' @param pdepth integer vector indicating the generation number for each
#' animal.
#' @param sparse logical flag. If \code{TRUE}, the result is a sparse matrix
#' of the Matrix package with the same values: a \code{ddiMatrix} when no two
#' animals have a kinship, otherwise a \code{dgCMatrix}. If \code{FALSE}, the
#' result is a base matrix.
#' @param twinRelations \code{NULL} (default, no-op) or a data.frame with
#' columns \code{id1}, \code{id2}, \code{code} declaring twin pairs (see
#' \code{\link{checkTwinRelations}}). Only \code{code == "MZ twin"} rows
#' affect the computed matrix -- \code{"DZ twin"}/\code{"UZ twin"} rows are
#' accepted but get zero special treatment, matching kinship2's own
#' \code{relation} mechanism. A declared MZ-twin pair's coefficient is
#' corrected to equal their shared self-kinship (genetic identity), and the
#' correction is propagated transitively (chained MZ declarations, e.g.
#' A-B and B-C, also correct the undeclared A-C pair) and to every relative
#' computed at a later pedigree depth through either twin -- not just the
#' declared pair's own cell. \code{twinRelations} is trusted as already
#' validated by \code{\link{checkTwinRelations}} (this function has no
#' \code{sex} parameter of its own and so cannot re-run that validator's full
#' rule set itself); only a cheap self-contained check (both ids present in
#' \code{id}) is performed here. See
#' \code{docs/planning/twin-relations-kinship-computation-plan.md} for the
#' full design rationale.
#' @param chrtype \code{"autosome"} (default) or \code{"x"}. When
#' \code{"autosome"}, behavior is unchanged from every prior version of this
#' function -- \code{sex} is not required and is ignored if supplied. When
#' \code{"x"}, computes X-chromosome kinship instead: a male's X comes from
#' his mother only (self-kinship 1, since he carries a single copy); a
#' female's X-linked kinship follows the same average-of-parents formula as
#' the autosomal case (self-kinship 0.5, as usual). A founder of unrecognized
#' \code{sex} gets \code{NA} only on its own diagonal cell and 0 with the other
#' founders, as in kinship2; an animal of unrecognized \code{sex} that has
#' parents in the pedigree gets \code{NA} kinship with everyone, itself
#' included. The MZ-twin correction
#' (\code{twinRelations}) applies inside this branch identically to the
#' autosomal branch. Ported from kinship2's
#' own \code{kinship.default()} X-linked branch; see
#' \code{docs/planning/kinship2-supplement-full-reproduction-plan.md} §3 for
#' the full design rationale.
#' @param sex \code{NULL} (default) or a character vector, the same length as
#' \code{id}, using this package's own internal sex codes (\code{sexCodes}):
#' \code{"M"}/\code{"F"}; any other value, including \code{NA}, is treated as
#' unknown). Required when \code{chrtype = "x"}; ignored (may be omitted)
#' when \code{chrtype = "autosome"}.
#'
#' @return A kinship square matrix
#'
#' @author Terry M. Therneau, Mayo Clinic (mayo.edu), original version
#'
#'
#' All of the code on the original S-Plus kinship function (originally
#' hosted on Terry Therneau's Mayo Clinic software page, offline since at
#' least 2019) was stated to be released under the GNU General Public
#' License (version 2 or later).
#'
#' The R version became the kinship2 package available on CRAN:
#' @references \url{https://cran.r-project.org/package=kinship2}
#'
#' The \code{chrtype = "x"} branch is ported from kinship2's own X-chromosome
#' kinship algorithm, described and worked (Table S2) in its supplementary
#' material:
#' @references Sinnwell JP, Therneau TM, Schaid DJ (2014). "The kinship2 R
#' Package for Pedigree Data." \emph{Human Heredity}, 78(2), 91-93.
#'
#' $Id: kinship.s,v 1.5 2003/01/04 19:07:53 therneau Exp $
#'
#' @references Create the kinship matrix, using the algorithm of K Lange,
#'  Mathematical and Statistical Methods for Genetic Analysis,
#'  Springer, 1997, p 71-72.
#'
#' @author as modified by M Raboin, 2014-09-08 14:44:26
#'
#' @export
#' @examples
#' library(nprcgenekeepr)
#' ped <- nprcgenekeepr::lacy1989Ped
#' ped$gen <- findGeneration(ped$id, ped$sire, ped$dam)
#' kmat <- kinship(ped$id, ped$sire, ped$dam, ped$gen)
#' ped
#' kmat
# Returns the n x n matrix of kinship coefficients of the animals in id
# (a base matrix, or a Matrix ddiMatrix / dgCMatrix when sparse is TRUE),
# by the recursion over generations, on the autosomes or the X chromosome,
# with declared identical twins made identical after each round.
kinship <- function(id, fatherId, motherId, pdepth, sparse = FALSE,
                    twinRelations = NULL, chrtype = "autosome", sex = NULL) {
  if (!(isTRUE(sparse) || isFALSE(sparse))) {
    stop("sparse must be TRUE or FALSE", call. = FALSE)
  }
  n <- length(id)
  if (n == 0L) {
    stop("id must hold at least one animal", call. = FALSE)
  }
  if (is.null(pdepth) || !is.atomic(pdepth)) {
    stop("pdepth must be a vector of generation numbers", call. = FALSE)
  }
  if (length(fatherId) != n || length(motherId) != n ||
        length(pdepth) != n) {
    stop("fatherId, motherId and pdepth must each be as long as id",
         call. = FALSE)
  }
  if (anyNA(pdepth)) {
    stop("pdepth must not be missing for any animal", call. = FALSE)
  }
  if (anyDuplicated(id) > 0L) {
    stop("All id values must be unique", call. = FALSE)
  }
  chrtype <- match.arg(casefold(chrtype), c("autosome", "x"))
  onX <- chrtype == "x"
  if (onX && (is.null(sex) || length(sex) != n)) {
    stop("invalid sex vector", call. = FALSE)
  }
  groups <- list()
  if (!is.null(twinRelations)) {
    mz <- which(as.character(twinRelations$code) == "MZ twin")
    first <- match(twinRelations$id1[mz], id)
    second <- match(twinRelations$id2[mz], id)
    if (anyNA(first) || anyNA(second)) {
      stop(mzTwinIdsAbsentMessage, call. = FALSE) # nolint: object_usage_linter.
    }
    if (length(mz) > 0L) {
      # nolint next: object_usage_linter. Defined in mzTwinGroups.R.
      groups <- split(seq_len(n), mzTwinGroups(first, second, n))
      groups <- unname(groups[lengths(groups) > 1L])
    }
  }

  father <- match(fatherId, id)
  mother <- match(motherId, id)
  diagonal <- seq(1.0, by = n + 1.0, length.out = n)
  kin <- matrix(0.0, n, n)
  u <- numeric(n)
  if (onX) {
    sexText <- as.character(sex)
    # nolint start: object_usage_linter. sexCodes is in helpers/sexCodes.R.
    isMale <- !is.na(sexText) & sexText == sexCodes[["male"]]
    isFemale <- !is.na(sexText) & sexText == sexCodes[["female"]]
    # nolint end
    start <- rep(NA_real_, n)
    start[isFemale] <- 0.5
    start[isMale] <- 1.0
    kin[diagonal] <- start
  } else {
    isMale <- logical(n)
    isFemale <- !isMale
    kin[diagonal] <- 0.5
  }

  for (d in 1L:max(pdepth)) {
    for (i in which(pdepth == d)) {
      f <- father[[i]]
      g <- mother[[i]]
      if (isFemale[[i]]) {
        rowF <- if (is.na(f)) u else kin[f, ]
        rowG <- if (is.na(g)) u else kin[g, ]
        value <- (rowF + rowG) / 2.0
        kin[i, ] <- value
        kin[, i] <- value
        uF <- if (is.na(f)) 0.0 else u[[f]]
        uG <- if (is.na(g)) 0.0 else u[[g]]
        u[[i]] <- (uF + uG) / 2.0
        kinFG <- if (is.na(f) && is.na(g)) {
          0.0
        } else if (is.na(f)) {
          u[[g]]
        } else if (is.na(g)) {
          u[[f]]
        } else {
          kin[f, g]
        }
        kin[i, i] <- (1.0 + kinFG) / 2.0
      } else if (isMale[[i]]) {
        value <- if (is.na(g)) u else kin[g, ]
        kin[i, ] <- value
        kin[, i] <- value
        u[[i]] <- if (is.na(g)) 0.0 else u[[g]]
        kin[i, i] <- 1.0
      } else {
        kin[i, ] <- NA_real_
        kin[, i] <- NA_real_
        u[[i]] <- NA_real_
      }
    }
    for (members in groups) {
      for (a in members) {
        kin[a, setdiff(members, a)] <- kin[a, a]
      }
    }
  }

  dimnames(kin) <- list(id, id)
  if (isFALSE(sparse)) {
    return(kin)
  }

  matrixClass <- function(name) {
    methods::getClass(name, where = asNamespace("Matrix"))
  }
  rows <- vector("list", n)
  for (j in seq_len(n)) {
    column <- kin[, j]
    rows[[j]] <- which(is.na(column) | column != 0.0)
  }
  counts <- lengths(rows)
  rowIndex <- unlist(rows, use.names = FALSE)
  offDiagonal <- any(rowIndex != rep.int(seq_len(n), counts))
  if (!offDiagonal && !anyNA(u)) {
    return(methods::new(matrixClass("ddiMatrix"), Dim = c(n, n),
                        Dimnames = dimnames(kin), diag = "N",
                        x = as.double(kin[diagonal])))
  }
  cells <- rowIndex + rep.int(seq(0.0, by = n, length.out = n), counts)
  methods::new(matrixClass("dgCMatrix"), Dim = c(n, n),
               Dimnames = dimnames(kin),
               i = rowIndex - 1L, p = c(0L, cumsum(counts)),
               x = kin[cells], factors = list())
}

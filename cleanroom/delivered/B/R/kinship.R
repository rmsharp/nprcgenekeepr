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

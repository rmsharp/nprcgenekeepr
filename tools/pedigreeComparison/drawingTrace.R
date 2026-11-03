## The Phase 2 drawing checks (docs/planning/standalone-pedigree-package-
## plan.md, Phase 2): read every drawn line of a pedigree drawing the way a
## reader does, and compare the parents it shows with the pedigree. The
## captures in drawingCapture.R hand each package's drawing over as two
## tables: `symbols` (id, x, y, w, h: each drawn animal's centre, y growing
## toward later generations, and its drawn width and height, 0 for a point)
## and `segments` (x0, y0, x1, y1, dashed). Tests: tests/test_drawingTrace.R.

## ---- reading the lines ----------------------------------------------------

## The stretch of segment (x0, y0)-(x1, y1) inside the box [xmin, xmax] x
## [ymin, ymax], as the parameters c(t0, t1) along the segment, or NULL when
## it misses the box (Liang-Barsky clipping).
clipToBox <- function(x0, y0, x1, y1, xmin, xmax, ymin, ymax) {
  p <- c(x0 - x1, x1 - x0, y0 - y1, y1 - y0)
  q <- c(x0 - xmin, xmax - x0, y0 - ymin, ymax - y0)
  t0 <- 0.0
  t1 <- 1.0
  for (k in 1L:4L) {
    if (p[k] == 0.0) {
      if (q[k] < 0.0) {
        return(NULL)
      }
    } else if (p[k] < 0.0) {
      t0 <- max(t0, q[k] / p[k])
    } else {
      t1 <- min(t1, q[k] / p[k])
    }
  }
  if (t0 > t1) NULL else c(t0, t1)
}

## Cut each segment where it enters or leaves a symbol (its box widened by
## tol on every side). Partway along, a drawn box cuts a segment only if the
## segment runs inside it for at least 5% of its smaller side: a line that
## grazes or clips a sliver of a corner (Pedixplorer's 3-decimal rounding)
## is not cut. Returns the pieces outside the symbols, one row
## each, with s0 and s1 the row of the symbol at the piece's start and end,
## or NA where that end is free.
splitAtSymbols <- function(segments, symbols, tol) {
  hw <- symbols$w / 2.0 + tol
  hh <- symbols$h / 2.0 + tol
  piece <- function(s, ta, tb, sa, sb) {
    data.frame(
      x0 = s$x0 + ta * (s$x1 - s$x0), y0 = s$y0 + ta * (s$y1 - s$y0),
      x1 = s$x0 + tb * (s$x1 - s$x0), y1 = s$y0 + tb * (s$y1 - s$y0),
      s0 = sa, s1 = sb
    )
  }
  out <- lapply(seq_len(nrow(segments)), function(k) {
    s <- segments[k, ]
    near <- which(
      pmax(s$x0, s$x1) >= symbols$x - hw & pmin(s$x0, s$x1) <= symbols$x + hw &
        pmax(s$y0, s$y1) >= symbols$y - hh & pmin(s$y0, s$y1) <= symbols$y + hh
    )
    cuts <- do.call(rbind, lapply(near, function(j) {
      tt <- clipToBox(
        s$x0, s$y0, s$x1, s$y1, symbols$x[j] - hw[j], symbols$x[j] + hw[j],
        symbols$y[j] - hh[j], symbols$y[j] + hh[j]
      )
      if (is.null(tt)) {
        return(NULL)
      }
      partway <- tt[1L] > 0.0 && tt[2L] < 1.0
      if (partway && symbols$w[j] > 0.0 && symbols$h[j] > 0.0) {
        inside <- clipToBox(
          s$x0, s$y0, s$x1, s$y1, symbols$x[j] - symbols$w[j] / 2.0,
          symbols$x[j] + symbols$w[j] / 2.0, symbols$y[j] - symbols$h[j] / 2.0,
          symbols$y[j] + symbols$h[j] / 2.0
        )
        chord <- if (is.null(inside)) 0.0 else (inside[2L] - inside[1L]) *
          sqrt((s$x1 - s$x0)^2L + (s$y1 - s$y0)^2L)
        if (chord < 0.05 * min(symbols$w[j], symbols$h[j])) {
          return(NULL)
        }
      }
      c(tt, j)
    }))
    if (is.null(cuts)) {
      return(piece(s, 0.0, 1.0, NA_integer_, NA_integer_))
    }
    cuts <- cuts[order(cuts[, 1L]), , drop = FALSE]
    pieces <- list()
    t <- 0.0
    from <- NA_integer_
    for (r in seq_len(nrow(cuts))) {
      if (cuts[r, 1L] > t) {
        pieces[[length(pieces) + 1L]] <- piece(
          s, t, cuts[r, 1L], from, as.integer(cuts[r, 3L])
        )
      }
      t <- max(t, cuts[r, 2L])
      from <- as.integer(cuts[r, 3L])
    }
    if (t < 1.0) {
      pieces[[length(pieces) + 1L]] <- piece(s, t, 1.0, from, NA_integer_)
    }
    do.call(rbind, pieces)
  })
  do.call(rbind, out)
}

## The distance from the point (px, py) to each segment (x0, y0)-(x1, y1).
pointToSegments <- function(px, py, x0, y0, x1, y1) {
  dx <- x1 - x0
  dy <- y1 - y0
  len2 <- dx^2L + dy^2L
  t <- ifelse(len2 > 0.0, ((px - x0) * dx + (py - y0) * dy) / len2, 0.0)
  t <- pmin(1.0, pmax(0.0, t))
  sqrt((x0 + t * dx - px)^2L + (y0 + t * dy - py)^2L)
}

## Which pieces form one connected line: a piece joins every piece that one
## of its free ends touches (end to end, or partway along). An end at a
## symbol joins nothing, so lines that meet at an animal stay apart.
## Returns one group number per piece.
joinPieces <- function(pieces, tol) {
  group <- seq_len(nrow(pieces))
  find <- function(i) {
    while (group[i] != i) i <- group[i]
    i
  }
  for (k in seq_len(nrow(pieces))) {
    ends <- list(
      if (is.na(pieces$s0[k])) c(pieces$x0[k], pieces$y0[k]),
      if (is.na(pieces$s1[k])) c(pieces$x1[k], pieces$y1[k])
    )
    for (e in Filter(Negate(is.null), ends)) {
      d <- pointToSegments(
        e[1L], e[2L], pieces$x0, pieces$y0, pieces$x1, pieces$y1
      )
      for (j in which(d <= tol)) {
        a <- find(k)
        b <- find(j)
        if (a != b) group[b] <- a
      }
    }
  }
  vapply(seq_along(group), find, integer(1L))
}

## The parents each drawn child shows. A child is an animal that a line
## rises from; the parents are the animals that the same connected line
## leaves sideways or downward. Dashed lines (links between two drawings of
## one animal) and marks across a symbol (a segment whose midpoint lies
## inside it and whose ends lie within its box widened to twice its size, as
## the deceased slash) are not read as lines. Returns one row
## per child and line: child, and parents as sorted ids joined by commas
## ("" when the line reaches no animal).
drawnParentLinks <- function(symbols, segments, tol = 1.0e-6) {
  none <- data.frame(
    child = character(), parents = character(),
    stringsAsFactors = FALSE
  )
  segments <- segments[!segments$dashed, , drop = FALSE]
  if (nrow(segments) > 0L && nrow(symbols) > 0L) {
    mx <- (segments$x0 + segments$x1) / 2.0
    my <- (segments$y0 + segments$y1) / 2.0
    mark <- vapply(seq_along(mx), function(k) {
      any(abs(mx[k] - symbols$x) < symbols$w / 2.0 &
        abs(my[k] - symbols$y) < symbols$h / 2.0 &
        pmax(
          abs(segments$x0[k] - symbols$x), abs(segments$x1[k] - symbols$x)
        ) <= symbols$w &
        pmax(
          abs(segments$y0[k] - symbols$y), abs(segments$y1[k] - symbols$y)
        ) <= symbols$h)
    }, logical(1L))
    segments <- segments[!mark, , drop = FALSE]
  }
  if (nrow(segments) == 0L) {
    return(none)
  }
  pieces <- splitAtSymbols(segments, symbols, tol)
  pieces$group <- joinPieces(pieces, tol)
  ## Each end at a symbol: which symbol, which line, and whether the piece
  ## rises from it (a child) or not (a parent).
  ends <- rbind(
    data.frame(
      symbol = pieces$s0, group = pieces$group,
      rises = pieces$y1 - pieces$y0 < -tol
    ),
    data.frame(
      symbol = pieces$s1, group = pieces$group,
      rises = pieces$y0 - pieces$y1 < -tol
    )
  )
  ends <- unique(ends[!is.na(ends$symbol), , drop = FALSE])
  rows <- lapply(split(ends, ends$group), function(g) {
    kids <- unique(g$symbol[g$rises])
    if (length(kids) == 0L) {
      return(NULL)
    }
    parents <- sort(unique(symbols$id[g$symbol[!g$rises]]))
    data.frame(
      child = symbols$id[kids], parents = paste(parents, collapse = ","),
      stringsAsFactors = FALSE
    )
  })
  rows <- do.call(rbind, rows)
  if (is.null(rows)) none else `rownames<-`(rows, NULL)
}

## ---- comparing with the pedigree ------------------------------------------

## One row per animal of `ped` (id, sire, dam): its known parents
## (expected), the parent sets drawn for it (drawn, "|" between appearances
## that differ), and a status: "right" (every drawn set is the pedigree's),
## "plus others" (every drawn set holds the pedigree's parents, and some
## also hold other animals, joined by shared lines), "wrong" (a drawn set
## lacks a true parent), "missing" (drawn, with parents, but no
## line reaches them), "not drawn" (has parents but is absent from
## `drawnIds`), "extra" (no known parents, drawn with some) or "no parents".
compareDrawnLinks <- function(links, ped, drawnIds) {
  splitIds <- function(x) strsplit(x, ",", fixed = TRUE)
  rows <- lapply(seq_len(nrow(ped)), function(k) {
    id <- ped$id[k]
    expectedIds <- sort(unique(stats::na.omit(c(ped$sire[k], ped$dam[k]))))
    expected <- paste(expectedIds, collapse = ",")
    sets <- links$parents[links$child == id & nzchar(links$parents)]
    drawnSets <- unique(lapply(splitIds(sets), sort))
    sets <- vapply(drawnSets, paste, character(1L), collapse = ",")
    status <- if (!nzchar(expected)) {
      if (length(sets) == 0L) "no parents" else "extra"
    } else if (!(id %in% drawnIds)) {
      "not drawn"
    } else if (length(sets) == 0L) {
      "missing"
    } else if (all(sets == expected)) {
      "right"
    } else if (all(vapply(drawnSets, function(d) {
      all(expectedIds %in% d)
    }, logical(1L)))) {
      "plus others"
    } else {
      "wrong"
    }
    data.frame(
      id = id, expected = expected, drawn = paste(sets, collapse = " | "),
      status = status, stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

## ---- the feature pedigree -------------------------------------------------

## A made-up pedigree with every feature the drawing comparison looks at: all
## four sex codes (U and H children), two conditions (each alone and both
## together), deceased animals, an MZ pair (T1, T2) and a DZ pair (T3, T4),
## matings of half siblings (A x H share S1; K1 x T4 share S2) and a male
## with three mates (S2: D2, D3, T1). Every animal has both parents or
## neither, and no id has an underscore (Pedixplorer refuses one).
featurePedigree <- function() {
  ped <- data.frame(
    id = c(
      "S1", "D1", "S2", "D2", "D3", "A", "T1", "T2", "H", "T3", "T4",
      "U1", "K1", "X", "H1", "Y"
    ),
    sire = c(
      NA, NA, NA, NA, NA, "S1", "S1", "S1", "S1", "S2", "S2", "S2",
      "S2", "A", "A", "K1"
    ),
    dam = c(
      NA, NA, NA, NA, NA, "D1", "D1", "D1", "D3", "D2", "D2", "D3",
      "T1", "H", "H", "T4"
    ),
    sex = c(
      "M", "F", "M", "F", "F", "M", "F", "F", "F", "M", "F", "U", "M", "F",
      "H", "M"
    ),
    stringsAsFactors = FALSE
  )
  ped$affected1 <- ped$id %in% c("D1", "T1", "T2", "X")
  ped$affected2 <- ped$id %in% c("S2", "T2", "U1")
  ped$deceased <- ped$id %in% c("S1", "X")
  twins <- data.frame(
    id1 = c("T1", "T3"), id2 = c("T2", "T4"), code = c("MZ twin", "DZ twin"),
    stringsAsFactors = FALSE
  )
  list(ped = ped, twins = twins)
}

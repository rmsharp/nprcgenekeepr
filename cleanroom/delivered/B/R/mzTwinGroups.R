# The message kinship() stops with when an MZ twin id is not in id.
mzTwinIdsAbsentMessage <-
  # nolint next: nonportable_path_linter. A message, not a path.
  "All twinRelations id1/id2 values must be present in id."

# Returns an integer vector of length n: for each position, the smallest
# position of the group that chains of (first, second) pairs join it to.
mzTwinGroups <- function(first, second, n) {
  parent <- seq_len(n)
  findRoot <- function(p) {
    while (parent[[p]] != p) {
      p <- parent[[p]]
    }
    p
  }
  for (k in seq_along(first)) {
    a <- findRoot(as.integer(first[[k]]))
    b <- findRoot(as.integer(second[[k]]))
    if (a != b) {
      parent[[max(a, b)]] <- min(a, b)
    }
  }
  # Every parent is at or below its position, so one pass upward resolves.
  for (p in seq_len(n)) {
    parent[[p]] <- parent[[parent[[p]]]]
  }
  parent
}

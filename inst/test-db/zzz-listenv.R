## All tests that involve the 'listenv' package are in this file, because
## 'listenv' is an optional package. Each of them is skipped if 'listenv' is
## not installed. Corresponding tests for lists and regular environments are
## in the other files.

make_test(title = "%<-% to listenv - by index and name", args = list(lazy = c(FALSE, TRUE)), tags = c("%<-%", "lazy", "listenv"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  x[[1]] %<-% { 1L } %lazy% lazy
  x[[3]] %<-% { 3L } %lazy% lazy
  stopifnot(length(x) == 3L, length(names(x)) == 0L)
  x[[2]] %<-% { 0L } %lazy% lazy

  ## Assign to an existing and a new element by name
  names(x) <- c("a", "b", "c")
  x$b %<-% { 2L } %lazy% lazy
  x$d %<-% { 4L } %lazy% lazy
  stopifnot(identical(names(x), c("a", "b", "c", "d")))
  stopifnot(identical(as.list(x), list(a = 1L, b = 2L, c = 3L, d = 4L)))
})


make_test(title = "%<-% to listenv - multiple dimensions", args = list(lazy = c(FALSE, TRUE)), tags = c("%<-%", "lazy", "listenv"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  length(x) <- 4L
  dim(x) <- c(2L, 2L)
  for (cc in 1:2) {
    for (rr in 1:2) {
      x[[rr, cc]] %<-% { 10L * rr + cc } %lazy% lazy
    }
  }
  stopifnot(identical(dim(x), c(2L, 2L)))
  stopifnot(identical(x[[2, 1]], 21L))
  stopifnot(identical(unlist(as.list(x)), c(11L, 21L, 12L, 22L)))
})


make_test(title = "%<-% to listenv - errors", args = list(lazy = c(FALSE, TRUE)), tags = c("%<-%", "lazy", "error", "listenv"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  y <- listenv::listenv()
  for (ii in 1:3) {
    y[[ii]] %<-% {
      if (ii %% 2 == 0) stop("Woops!")
      ii
    } %lazy% lazy
  }
  res <- tryCatch(as.list(y), error = identity)
  stopifnot(inherits(res, "error"))

  z <- y[c(1, 3)]
  z <- unlist(z)
  stopifnot(all(z == c(1, 3)))

  res <- tryCatch(y[[2]], error = identity)
  stopifnot(inherits(res, "error"))
  res <- tryCatch(y[1:2], error = identity)
  stopifnot(inherits(res, "error"))
})


make_test(title = "%<-% to listenv - random seeds", args = list(lazy = c(FALSE, TRUE)), tags = c("%<-%", "lazy", "rng", "seed", "listenv"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  seeds <- list(42L, 43L)
  y0 <- lapply(seeds, FUN = function(seed) {
    value(future(rnorm(1L), seed = seed))
  })

  y <- listenv::listenv()
  for (ii in seq_along(seeds)) {
    y[[ii]] %<-% { rnorm(1L) } %seed% seeds[[ii]] %lazy% lazy
  }
  stopifnot(identical(as.list(y), y0))
})


make_test(title = "futureOf() and futures() on listenv", args = list(lazy = c(FALSE, TRUE)), tags = c("%<-%", "futureOf", "futures", "lazy", "listenv", "containers", "frontend"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  x$a %<-% { 1L } %lazy% lazy
  x$b <- 2L
  x$c <- future(3L, lazy = lazy)

  f <- futureOf(x$a)
  stopifnot(
    inherits(f, "Future"),
    identical(futureOf(x[["a"]]), f),
    identical(futureOf(x[[1]]), f),
    identical(futureOf("a", envir = x), f),
    identical(futureOf(x$c), x$c)
  )

  fs <- futures(x)
  stopifnot(
    identical(names(fs), names(x)),
    identical(fs$a, f),
    identical(fs$b, 2L),
    identical(fs$c, x$c)
  )

  stopifnot(identical(x$a, 1L), identical(value(x$c), 3L))
})


make_test(title = "value(<listenv>)", args = list(lazy = c(FALSE, TRUE), inorder = c(TRUE, FALSE)), tags = c("value", "lazy", "reduce", "listenv", "containers"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  x$a <- future({ Sys.sleep(0.2); 1L }, lazy = lazy)
  x$b <- 2L
  x$c <- future(3L, lazy = lazy)
  x$d %<-% { 4L } %lazy% lazy

  v <- value(x, inorder = inorder)
  stopifnot(identical(as.list(v), list(a = 1L, b = 2L, c = 3L, d = 4L)))

  v <- value(x, reduce = "+", inorder = inorder)
  stopifnot(identical(v, 10L))
})


make_test(title = "value(<listenv>, idxs)", tags = c("value", "listenv"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  for (kk in 1:3) x[[kk]] <- future(kk * 10L)

  v <- value(x, idxs = 2)
  stopifnot(identical(unlist(v, use.names = FALSE), 20L))

  v <- value(x, idxs = c(1, 3))
  stopifnot(identical(unlist(v, use.names = FALSE), c(10L, 30L)))

  names(x) <- c("a", "b", "c")
  v <- value(x, idxs = c("a", "c"))
  stopifnot(identical(unlist(v, use.names = FALSE), c(10L, 30L)))
})


make_test(title = "resolve(<listenv>)", args = list(lazy = c(FALSE, TRUE)), tags = c("resolve", "lazy", "listenv", "containers"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  x$a <- future(1L, lazy = lazy)
  x$b %<-% { 2L } %lazy% lazy
  x$c <- 3L
  y <- resolve(x)
  stopifnot(
    identical(y, x),
    resolved(x$a),
    resolved(futureOf(x$b)),
    identical(value(x$a), 1L),
    identical(x$b, 2L),
    identical(x$c, 3L)
  )
})


make_test(title = "resolve(<listenv>, idxs) - only resolves selected elements", tags = c("resolve", "listenv", "containers"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  x$a <- future(1L, lazy = TRUE)
  x$b <- future(2L, lazy = TRUE)
  x$c <- future(3L, lazy = TRUE)
  y <- resolve(x, idxs = 1L)
  stopifnot(
    identical(y, x),
    resolved(x$a),
    identical(x$b[["state"]], "created"),
    identical(x$c[["state"]], "created")
  )
  y <- resolve(x, idxs = "c")
  stopifnot(
    identical(y, x),
    resolved(x$c),
    identical(x$b[["state"]], "created")
  )
  stopifnot(identical(value(x$b), 2L))
})


make_test(title = "cancel(<listenv>)", tags = c("cancel", "listenv", "containers"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }

  x <- listenv::listenv()
  x[[1]] <- future(1L, lazy = TRUE)
  x[[2]] <- 2L
  cancel(x)
  stopifnot(
    inherits(tryCatch(value(x[[1]]), error = identity), "FutureCanceledError"),
    identical(x[[2]], 2L)
  )
})


make_test(title = "future() - listenv as a global variable", args = list(lazy = c(FALSE, TRUE)), tags = c("future", "globals", "lazy", "listenv", "devel"), {
  if (!requireNamespace("listenv", quietly = TRUE)) {
    future.tests::skip_test("Test requires the 'listenv' package")
  }
  if (!value(future(nzchar(system.file(package = "listenv"))))) {
    future.tests::skip_test("Test requires the 'listenv' package on the worker")
  }

  ## Older versions do not tell future that package 'listenv' is needed
  if (utils::packageVersion("listenv") < "1.2.0") {
    future.tests::skip_test("Test requires listenv (>= 1.2.0)")
  }

  ## The 'listenv' package must be loaded also where the future is
  ## evaluated. If not, length() and [[() give the wrong results.
  x <- listenv::listenv(a = 10L, b = 20L)
  f <- future({
    list(length = length(x), names = names(x), first = x[[1]], b = x$b)
  }, lazy = lazy)
  v <- value(f)
  stopifnot(identical(v, list(length = 2L, names = c("a", "b"), first = 10L, b = 20L)))
})

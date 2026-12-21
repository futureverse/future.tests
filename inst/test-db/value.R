## Tests on value() for lists of futures

make_test(title = "value(<list>) - reduce with 'init' attribute", args = list(inorder = c(TRUE, FALSE)), tags = c("value", "reduce"), {
  fs <- list(
    future(1),
    future({ Sys.sleep(0.5); 2 }),
    future(3)
  )
  reduce <- structure(function(x, y) x + y, init = 100)
  v <- value(fs, reduce = reduce, inorder = inorder)
  stopifnot(identical(v, 106))
})


make_test(title = "value(<list>) - arguments 'stdout' and 'signal'", args = list(inorder = c(TRUE, FALSE)), tags = c("value", "stdout", "conditions"), {
  ## stdout = FALSE: Standard output is not relayed
  f <- future({ cat("hello\n"); 42 })
  out <- utils::capture.output({
    v <- value(list(f), stdout = FALSE, inorder = inorder)
  })
  stopifnot(identical(v, list(42)), length(out) == 0L)

  ## stdout = TRUE: Standard output is relayed
  f <- future({ cat("hello\n"); 42 })
  out <- utils::capture.output({
    v <- value(list(f), stdout = TRUE, inorder = inorder)
  })
  stopifnot(identical(v, list(42)), identical(out, "hello"))

  ## signal = FALSE: Errors are returned, not signaled
  f <- future(stop("boom"))
  v <- value(list(f), signal = FALSE, inorder = inorder)
  stopifnot(
    is.list(v), length(v) == 1L,
    inherits(v[[1]], "error"),
    conditionMessage(v[[1]]) == "boom"
  )
})


make_test(title = "value(<list>) - an error cancels and resolves the remaining futures", args = list(inorder = c(TRUE, FALSE)), tags = c("value", "cancel", "resolve", "error"), reset_workers = TRUE, {
  ## The first future is still running when the second one fails
  fs <- list(
    future({ Sys.sleep(1.0); 1 }),
    future({ Sys.sleep(0.1); stop("boom") })
  )
  res <- tryCatch(value(fs, inorder = inorder), error = identity)

  ## The error is the one produced by the future, and not an orchestration
  ## error, e.g. FutureInterruptError due to canceling a future
  stopifnot(
    inherits(res, "error"),
    !inherits(res, "FutureError"),
    conditionMessage(res) == "boom"
  )

  ## All futures are resolved when value() has signaled the error,
  ## regardless of the backend supporting interrupting futures or not
  stopifnot(all(resolved(fs)))
})


make_test(title = "value(<list>) - an error does not launch lazy futures", args = list(inorder = c(TRUE, FALSE)), tags = c("value", "lazy", "error"), {
  f1 <- future(stop("boom"))
  ## Make sure the first future has failed before calling value(), because
  ## value() launches lazy futures while waiting for others to resolve
  invisible(resolve(f1))
  f2 <- future(42, lazy = TRUE)
  stopifnot(f2[["state"]] %in% "created")

  res <- tryCatch(value(list(f1, f2), inorder = inorder), error = identity)
  stopifnot(inherits(res, "error"), conditionMessage(res) == "boom")

  ## The lazy future was never launched. It is canceled, if value() cancels
  ## the remaining futures (future >= 1.82.0)
  stopifnot(f2[["state"]] %in% c("created", "canceled"))
})


make_test(title = "value(<list>) - future resolving to an error object", args = list(inorder = c(TRUE, FALSE), drop = c(FALSE, TRUE)), tags = c("value", "error"), {
  ## A future returning an error object has not failed
  f <- future(simpleError("boom"))
  v1 <- value(f)
  stopifnot(inherits(v1, "simpleError"))

  ## ... and value(<list>) must return it as-is, too
  f <- future(simpleError("boom"))
  v2 <- value(list(f), inorder = inorder, drop = drop)
  stopifnot(is.list(v2), length(v2) == 1L, identical(v2[[1]], v1))
})


make_test(title = "value(<list>) - relays standard output and messages of all futures in order", args = list(drop = c(FALSE, TRUE)), tags = c("value", "stdout", "conditions"), {
  ## The second future is typically resolved first
  fs <- list(
    future({ Sys.sleep(1.0); cat("out-a\n"); message("msg-a"); 1 }),
    future({                 cat("out-b\n"); message("msg-b"); 2 })
  )

  msgs <- character(0L)
  out <- utils::capture.output({
    v <- withCallingHandlers({
      value(fs, drop = drop)
    }, message = function(m) {
      msgs <<- c(msgs, conditionMessage(m))
      invokeRestart("muffleMessage")
    })
  })

  stopifnot(
    identical(v, list(1, 2)),
    identical(out, c("out-a", "out-b")),
    identical(msgs, c("msg-a\n", "msg-b\n"))
  )
})


make_test(title = "value(..., drop = TRUE) - signals FutureDroppedError on subsequent value()", args = list(lazy = c(FALSE, TRUE)), tags = c("value", "drop", "error", "lazy"), {
  f <- future(42L, lazy = lazy)
  v <- value(f, drop = TRUE)
  stopifnot(identical(v, 42L))

  ## A subsequent value() on a dropped future signals FutureDroppedError
  res <- tryCatch(value(f), error = identity)
  print(res)
  stopifnot(inherits(res, "FutureDroppedError"), inherits(res, "FutureError"))

  ## Canceling a dropped future is a no-op; value() still signals FutureDroppedError
  f <- cancel(f)
  res2 <- tryCatch(value(f), error = identity)
  stopifnot(inherits(res2, "FutureDroppedError"))
})


make_test(title = "value(<environment>)", tags = c("value", "environment", "containers"), {
  env <- new.env(parent = emptyenv())
  env$a <- future(1L)
  env$b <- future(2L)
  env$c <- 3L

  v <- value(env)
  stopifnot(
    is.list(v),
    identical(v$a, 1L),
    identical(v$b, 2L),
    identical(v$c, 3L)
  )
})


make_test(title = "value(<list>) - relays standard output and messages in order with non-future elements", tags = c("value", "stdout", "conditions", "containers"), {
  fs <- list(
    future({ Sys.sleep(0.5); cat("out-a\n"); message("msg-a"); 1L }),
    future({                 cat("out-b\n"); message("msg-b"); 2L }),
    3L
  )

  msgs <- character(0L)
  out <- utils::capture.output({
    v <- withCallingHandlers({
      value(fs)
    }, message = function(m) {
      msgs <<- c(msgs, conditionMessage(m))
      invokeRestart("muffleMessage")
    })
  })

  stopifnot(
    identical(v, list(1L, 2L, 3L)),
    identical(out, c("out-a", "out-b")),
    identical(msgs, c("msg-a\n", "msg-b\n"))
  )
})

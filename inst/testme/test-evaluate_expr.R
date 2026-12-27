evaluate_expr <- future.tests:::evaluate_expr

message("*** evaluate_expr() ...")

for (output in eval(formals(evaluate_expr)$output)) {
  res <- evaluate_expr(quote({ print(42) }), output = output)
  str(res)  
  stopifnot(is.null(res$error), !is.null(res$value), res$value == 42)

  res <- evaluate_expr(quote({ stop(42) }), output = output)
  str(res)
  stopifnot(inherits(res$error, "error"), is.null(res$value))
}

message("*** evaluate_expr() - undo environment variables ...")

## On MS Windows, an unset environment variable might remain as an empty one
res <- evaluate_expr(quote({ Sys.setenv(FUTURE_TESTS_DUMMY = "1") }))
stopifnot(is.null(res$error), !nzchar(Sys.getenv("FUTURE_TESTS_DUMMY")))

message("*** evaluate_expr() - undo environment variables ... DONE")


message("*** evaluate_expr() - undo options ...")

## Not all options can be removed, e.g. 'warnPartialMatchArgs', which does
## not exist in a fresh R session in some versions of R
res <- evaluate_expr(quote({
  options(aaa.dummy = 1, warnPartialMatchArgs = FALSE, zzz.dummy = 1)
}))
stopifnot(
  is.null(res$error),
  is.null(getOption("aaa.dummy")),
  is.null(getOption("zzz.dummy"))
)

message("*** evaluate_expr() - undo options ... DONE")


message("*** evaluate_expr() ... DONE")

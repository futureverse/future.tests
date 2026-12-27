library(future.tests)

tests <- load_tests()

test <- tests[[1]]
print(test)

## Create default values
defaults <- test[["args"]]
defaults <- lapply(defaults, FUN = function(arg) arg[[1]])

result <- run_test(test, defaults = defaults)
print(result)


message("Test arguments that are functions ...")
t <- make_test({ FUN(2) }, title = "function argument", args = list(FUN = list(sqrt, identity)), register = FALSE)
res <- run_test(t, args = list(FUN = identity))
print(res)
stopifnot(is.null(res$error), identical(res$value, 2))

res <- run_test(t, defaults = list(FUN = identity))
stopifnot(is.null(res$error), identical(res$value, 2))

res <- run_tests(list(t), defaults = list(FUN = identity))[[1]]
stopifnot(is.null(res$error), identical(res$value, 2))

## Not among the functions declared by the test
res <- run_test(t, args = list(FUN = exp))
stopifnot(length(res$time) < 2L)

## Functions not specified as arguments are still ignored
t <- make_test({ stdout }, title = "stdout argument", args = list(stdout = TRUE), register = FALSE)
res <- tryCatch(run_test(t), error = identity)
stopifnot(inherits(res, "error"))
message("Test arguments that are functions ... DONE")

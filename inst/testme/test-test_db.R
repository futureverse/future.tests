library(future.tests)

tests <- load_tests()
message("Number of tests: ", length(tests))

df_tests <- do.call(rbind, tests)
print(df_tests)

tests_a <- subset_tests(tests, tags = "stdout")
df_tests <- do.call(rbind, tests_a)
print(df_tests)

tests_b <- subset_tests(tests, tags = "stdout", args = list(stdout = TRUE))
df_tests <- do.call(rbind, tests_b)
print(df_tests)

tests_c <- subset_tests(tests, args = list(stdout = TRUE))
df_tests <- do.call(rbind, tests_c)
print(df_tests)


message("load_tests() with an empty R_FUTURE_TESTS_ROOT ...")
old_root <- Sys.getenv("R_FUTURE_TESTS_ROOT", NA_character_)
old_opts <- options(future.tests.root = NULL)
Sys.setenv(R_FUTURE_TESTS_ROOT = "")
stopifnot(length(load_tests()) == length(tests))
if (is.na(old_root)) {
  Sys.unsetenv("R_FUTURE_TESTS_ROOT")
} else {
  Sys.setenv(R_FUTURE_TESTS_ROOT = old_root)
}
options(old_opts)
message("load_tests() with an empty R_FUTURE_TESTS_ROOT ... DONE")


message("subset_tests(args, defaults) ...")
t_lazy <- make_test(1, title = "lazy = FALSE only", args = list(lazy = FALSE), register = FALSE)
t_none <- make_test(1, title = "no args", register = FALSE)
defaults <- list(lazy = FALSE, globals = TRUE)
## The test's own arguments are respected also with defaults
stopifnot(length(subset_tests(list(t_lazy), args = list(lazy = TRUE), defaults = defaults)) == 0L)
stopifnot(length(subset_tests(list(t_lazy), args = list(lazy = FALSE), defaults = defaults)) == 1L)
## Tests without the argument fall back to the default value
stopifnot(length(subset_tests(list(t_none), args = list(lazy = TRUE), defaults = defaults)) == 0L)
stopifnot(length(subset_tests(list(t_none), args = list(lazy = FALSE), defaults = defaults)) == 1L)
message("subset_tests(args, defaults) ... DONE")


message("Tests only use the arguments they declare ...")
library(future)
## Test 'futureCall() - globals = list(a = 3)' used variable 'globals'
## without declaring it as an argument
titles <- vapply(tests, FUN = function(t) t$title, FUN.VALUE = NA_character_)
t <- tests[[which(titles == "futureCall() - globals = list(a = 3)")]]
stopifnot(identical(names(t$args), "lazy"))
for (lazy in t$args$lazy) {
  res <- run_test(t, args = list(lazy = lazy))
  print(res)
  stopifnot(!inherits(res$error, "error"))
}
message("Tests only use the arguments they declare ... DONE")


message("register_test() skips tests that are already registered ...")
n <- length(load_tests())
t1 <- make_test(1, title = "a test registered twice", register = FALSE)
register_test(t1)
register_test(t1)
stopifnot(length(load_tests()) == n + 1L)
## A different test with the same title is registered
t2 <- make_test(2, title = "a test registered twice", register = FALSE)
register_test(t2)
stopifnot(length(load_tests()) == n + 2L)
message("register_test() skips tests that are already registered ... DONE")

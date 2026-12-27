library(future.tests)
library(future)

message("*** Skip tests when packages are missing on workers ...")

## Emulate workers running in another environment, e.g. in a container, in a
## virtual machine, or on a remote machine, by using a worker that no longer
## finds packages installed in the package library of the main R session
cl <- parallelly::makeClusterPSOCK(1L)

## Packages needed by the worker itself must be attached before the package
## library is changed
void <- parallel::clusterEvalQ(cl, {
  library(future)
  if (getRversion() >= "4.1.0") {
    .libPaths(tempdir(), include.site = FALSE)
  } else {
    ## WORKAROUND: Argument 'include.site' was introduced in R 4.1.0
    assign(".lib.loc", c(tempdir(), .Library), envir = environment(.libPaths))
  }
  NULL
})

is_missing_on_worker <- function(pkg) {
  path <- parallel::clusterCall(cl, fun = system.file, package = pkg)[[1]]
  !nzchar(path)
}

oplan <- plan(cluster, workers = cl)

## Include also tests under development
oopts <- options(future.tests.devel = TRUE)
test_db("reset")
tests <- load_tests()

titles <- list(
  data.table = c(
    "future() - preserve R options (data.table)",
    "future() - 'data.table' inject"
  ),
  ff = c(
    "future() - can load 'ff' package",
    "future() - can attach 'ff' package",
    "future() - preserve R options (ff)"
  ),
  listenv = "future() - listenv as a global variable"
)

for (pkg in names(titles)) {
  message(sprintf("- package %s", sQuote(pkg)))

  ## The tests are skipped for other reasons, or not at all, if the package
  ## is not installed locally, or if it is available on the worker
  if (!requireNamespace(pkg, quietly = TRUE) || !is_missing_on_worker(pkg)) {
    message("  Nothing to test")
    next
  }

  for (title in titles[[pkg]]) {
    message(sprintf("  - %s", title))
    test <- tests[[title]]
    stopifnot(inherits(test, "Test"))
    defaults <- lapply(test[["args"]], FUN = function(arg) arg[[1]])
    result <- run_test(test, defaults = defaults)
    print(result)
    stopifnot(
      is.null(result[["error"]]),
      inherits(result[["skipped"]], "TestSkipped"),
      grepl("on the worker", conditionMessage(result[["skipped"]]), fixed = TRUE)
    )
  }
}

options(oopts)
plan(oplan)
parallel::stopCluster(cl)

message("*** Skip tests when packages are missing on workers ... DONE")

# Changelog

## Version (development version)

### Performance

- Loading the package is now much faster, because a test is compared in
  full only with registered tests that have the same title.

### Test Updates

- All tests that involve the **listenv** package are now in a single
  test file, and all of them are skipped if **listenv** is not
  installed. The other tests use lists and regular environments.

- Add tests for assigning futures to an environment where some of the
  futures give errors, `futures()` on an environment, and `value()` on
  an environment with argument `idxs`.

- Add tests for `%<-%` to list environments by index, by name, and with
  multiple dimensions, and with random seeds, and for `futureOf()`,
  `futures()`, `value()`, and `resolve()` on list environments.

- Add test asserting that a list environment can be used as a global
  variable in a future.

- Add test asserting that S4 methods of a package that is loaded, but
  not attached, are found when an S4 object of that package is used as a
  global variable in a future.

- Add test asserting that the error from a future that fails to launch,
  e.g. because a package is not installed, is signaled by `result()` and
  `value()`, and not by `future()`, `resolve()`, or `resolved()`.

### Bug Fixes

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  silently ignored misspelled command-line options, e.g.
  `--test-tag=rng`, which made it run other tests than requested. Now an
  unknown `--test*` option gives an error.

- The test on a worker that terminates failed on MS Windows, including R
  running in Wine, because the worker was never terminated; there,
  [`tools::SIGKILL`](https://rdrr.io/r/tools/pskill.html) is `NA`. The
  test now uses [`tools::SIGTERM`](https://rdrr.io/r/tools/pskill.html)
  on MS Windows.

- Test on future assignments with errors specified `%lazy%` on the
  surrounding `for` loop body instead of on the future assignment.

- Tests that require the **data.table**, **ff**, or **listenv** package
  on the parallel workers are now skipped if that package is not
  installed there. Previously, they only checked that the package was
  installed in the main R session, which resulted in test errors when
  the workers run in a different environment, e.g. in a Linux container,
  in a virtual machine, on a remote machine, or in Wine.

- Setting environment variable `R_FUTURE_TESTS_ROOT` to an empty value
  caused the package to fail to load. An empty value is now treated as
  if the environment variable is not set.

- [`run_test()`](https://future.tests.futureverse.org/reference/run_test.md)
  gave an error when a test argument specified via `args` or `defaults`
  was a function.

- If the state after a test could not be fully undone, then it was never
  dropped from the internal stack of states, which affected all tests
  run afterwards.

- If an R option added by a test could not be removed, then other
  options added by the same test might not have been removed, and
  [`evaluate_expr()`](https://future.tests.futureverse.org/reference/evaluate_expr.md)
  gave an error.

- On MS Windows, undoing environment variables could give an error, if a
  variable added by a test remained with an empty value.

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  did not shut down the current future plan if there was an error while
  running the tests.

- `check(plan = "plan")` called `plan` as-is, which silently ran the
  tests with the plan already set. Now it gives an error.

- [`print()`](https://rdrr.io/r/base/print.html) for `TestResult`
  displayed the captured output as an empty string, instead of `<none>`,
  when there was no output.

## Version 1.1.0

CRAN release: 2026-12-21

### Significant Changes

- Now requires **future** (\>= 1.83.0). Tests no longer check for, or
  work around, older versions of **future**.

### Test Updates

- Tests no longer assume that the **listenv** package is installed.
  Tests, or parts of tests, that require it are skipped otherwise.

- Add `cancel()` and `result()` test asserting that calling `result()`
  directly on a canceled future (both `lazy = FALSE`/`TRUE` and
  `interrupt = FALSE`/`TRUE`) signals a `FutureCanceledError` and
  preserves `state == "canceled"`.

- Add test asserting that `immediateCondition`s are signaled and
  recorded in `result(f)$conditions` when `value(f)` is called directly
  without a prior `resolved(f)` call.

- Add test asserting that an `interrupt` condition signaled during
  future evaluation is relayed as a `FutureInterruptError`, also when
  `conditions = character(0)` or `conditions = NULL`.

- Tighten the `result()`-on-canceled-future regression test to assert
  that a `FutureCanceledError` (not just `FutureInterruptError`) is
  signaled and that `f[["state"]] == "canceled"` is preserved when the
  future was canceled before finishing.

- Add tests asserting that misuse of the RNG, the global environment,
  connections, and graphics devices in a future is relayed as a
  `RngFutureWarning`, `GlobalEnvMisuseFutureWarning`,
  `ConnectionMisuseFutureWarning`, and `DeviceMisuseFutureWarning`, or
  the corresponding errors, depending on the `future.*.onMisuse`
  options.

- Add test asserting that changes to existing R options, environment
  variables, and the working directory made by a future do not leak to
  the next future evaluated on the same worker. The test is skipped for
  backends that do not reuse workers.

- Add tests asserting that (i) custom conditions, messages, and warnings
  are relayed with their classes, messages, and fields,

  \(ii\) errors are relayed with their class, message, and fields, also
  with `conditions = character(0)`, and (iii) argument `conditions`
  controls which conditions are captured and relayed, including the
  `exclude` attribute.

- Add test asserting that when a worker terminates abruptly while
  evaluating a future, `value()` signals a `FutureError`, and the
  backend remains usable for subsequent futures. The test is skipped for
  backends that evaluate futures in the current R session.

- Add tests for `future(..., label = ...)`, `futureOf()`, `futures()`,
  and infix operators `%label%`, `%globals%`, `%packages%`, and
  `%conditions%`.

- Add container tests for `resolve(<environment/listenv>, idxs)`,
  `value(<environment>)`, `value(<list>)` relaying stdout/messages in
  order with non-future elements, and `cancel()` on `list`, `listenv`,
  and `environment` containers.

- Add test for RNG reproducibility with `future(..., seed = TRUE)` and
  `future(..., seed = <integer>)`.

- Add test for `value(..., drop = TRUE)` asserting that a subsequent
  `value()` signals `FutureDroppedError` and that `cancel()` on a
  dropped future is a no-op.

- Add `FutureBackend` API tests for
  [`print()`](https://rdrr.io/r/base/print.html), `listFutures()`, and
  `maxSizeOfObjects` rejecting oversized globals.

- Add tests for `reset()` on finished, failed, canceled, and running
  futures.

- Add test for `nbrOfFreeWorkers()`, including `background = TRUE` and
  verifying that free workers decrement while a future is running and
  are restored after `value()`.

- Add test asserting that after
  `future(..., packages = "missing-package")` fails, the future is not
  left in a `"submitted"` or `"running"` state, can be `reset()`, frees
  its worker slot, and leaves the backend usable for subsequent futures.

- Add test asserting that `resolved()` does not update the RNG state.

- Now asserting that immediate conditions are relayed, where possible.

- The test for `cancel()` and `value()` now asserts that `value()` on a
  canceled future signals a `FutureCanceledError`, which inherits from
  `FutureInterruptError`, also when canceled with `interrupt = FALSE`,
  when the backend does not support interrupts, and for lazy futures. A
  new test asserts the same for a future that has already been
  collected. The new assertions are skipped when testing against a
  version of the **future** package that does not yet include the
  corresponding bug fix.

- Add tests for `value()` on lists of futures asserting that (i)
  argument `init` of `reduce`, and arguments `stdout` and `signal`, are
  respected also with `inorder = FALSE`, (ii) an error cancels and
  resolves the remaining futures, without launching lazy ones,

  \(iii\) a future that returns an error object is not mistaken for a
  failed future, and (iv) standard output and messages of all futures
  are relayed in order also with `drop = TRUE`.

- Add test asserting that `futureCall()` passes language objects, e.g.
  symbols and calls, in argument `args` as-is to `FUN`.

- The above tests are skipped when testing against a version of the
  **future** package that does not yet include the corresponding bug
  fix.

- Add tests for (i) globals specified as a character vector with
  attributes `add` and `ignore`, (ii) unused variables not being
  exported as globals, (iii) a global `...` together with a global
  `...future.FUN()`, (iv) switching plan while a future is running,

  \(v\) repeated `value()` on an interrupted future, (vi) launching many
  futures without leaving unused connections behind, (vii) immediate
  conditions not being re-signaled, and (viii) `makeClusterFuture()`
  passing language objects as-is and supporting `clusterEvalQ()` that
  only attaches packages.

- Add tests for (i) `future(..., packages = "missing-package")`
  signaling an error, (ii) `value(<listenv>, idxs)`, (iii)
  `value(<list>, reduce = structure("+", init = 42))`, (iv) `result()`
  on a canceled and interrupted future, and (v) errors from a
  `makeClusterFuture()` cluster being signaled as by other clusters.

### New Features

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  gained argument `index` and command-line option `--test-index=<index>`
  for running a subset of the tests by their numbers,
  e.g. `--test-index=42` and `--test-index=2:13,14`.

- [`run_tests()`](https://future.tests.futureverse.org/reference/run_tests.md)
  gained argument `timeout`.

### Bug Fixes

- [`check_plan()`](https://future.tests.futureverse.org/reference/check_plan.md)
  reported `Package: ???` instead of the backend package and version for
  tweaked future plans, e.g. `plan(multisession, workers = 2)`.

- Loading the package overwrote options `future.tests.debug` and
  `mc.cores`, if already set. Now they are only set if not already set,
  except that command-line option `--cores=<n>` still sets `mc.cores`.

- `run_test(local = FALSE)` and `check(local = FALSE)` left the test
  arguments, e.g. `lazy`, `globals`, and `stdout`, behind in the
  evaluation environment, which by default is the global environment,
  overwriting any existing variables with the same names. Now such
  variables are removed or restored afterward.

- Test ‘futureCall() - globals = list(a = 3)’ used variable `globals`
  without declaring it as a test argument, which caused it to fail when
  run without `globals` among the default arguments, e.g. via
  [`run_tests()`](https://future.tests.futureverse.org/reference/run_tests.md).

- Popping the internal test-state stack when it was empty, e.g. after
  resetting it, removed all environment variables and options. Now it
  produces an error instead.

- [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) for a
  `TestResult` reported a skipped test as successful,
  i.e. `success = TRUE`, whereas
  [`print()`](https://rdrr.io/r/base/print.html) reports it as
  `Success: NA`. Now `success` is `NA` also for skipped tests.

- When the future plan could not be restored after a test, an obscure
  ‘invalid argument type’ error message was produced instead of
  reporting that the plan differed.

- `check(timeout = <seconds>)` no longer leaves option
  `future.tests.timeout` set after returning.

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  failed to set the future plan when the specified plan contained the
  word “plan”, e.g. `--test-plan=planned::foo`.

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  ignored command-line options `--session-info` and `--debug`.

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  produced garbled output with interleaved spinner frames and test
  titles when standard output or standard error was not a terminal,
  e.g. when the output was piped or written to a log file. The in-place
  progress is now only shown when both are terminals, which can be
  overridden by option `future.tests.progress`.

- [`check_plan()`](https://future.tests.futureverse.org/reference/check_plan.md)
  and [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) for
  tests coerced character test arguments to factors.

- [`check_plan()`](https://future.tests.futureverse.org/reference/check_plan.md)
  failed with error ‘is_string(left) is not TRUE’ when the call of the
  current future plan was long, e.g. when using `--test-plan=` with a
  cluster of several workers.

- `check_plan(defaults = list())` silently skipped tests without
  arguments.

- `run_tests(defaults = NULL)` failed with an error.

- [`run_tests()`](https://future.tests.futureverse.org/reference/run_tests.md)
  failed with its default arguments, because tests that declare
  arguments, e.g. `lazy`, required those to be specified via `defaults`
  or to exist in `envir`. Now such arguments default to the first value
  declared by the test.

- [`run_test()`](https://future.tests.futureverse.org/reference/run_test.md)
  recorded and restored the variables of its own call frame instead of
  those of the environment where the test is evaluated, so variables
  created by a test with `local = FALSE` were never removed.

- [`run_test()`](https://future.tests.futureverse.org/reference/run_test.md)
  would use a function as the value of a missing test argument when a
  function of the same name existed,
  e.g. [`stdout()`](https://rdrr.io/r/base/showConnections.html),
  instead of reporting the argument as missing.

- [`make_test()`](https://future.tests.futureverse.org/reference/make_test.md)
  accepted a missing title (`NA`).

- [`evaluate_expr()`](https://future.tests.futureverse.org/reference/evaluate_expr.md)
  and
  [`run_test()`](https://future.tests.futureverse.org/reference/run_test.md)
  would fail with a ‘reached elapsed time limit’ error when a test timed
  out.

- `subset_tests(args, defaults)` ignored the arguments of the tests.

- [`along_test_plans()`](https://future.tests.futureverse.org/reference/along_test_plans.md)
  dropped errors and `NULL` results. Errors are now returned as the
  result for the plan, and evaluation continues.

### Miscellaneous

- Package **utils** is now declared as an imported package instead of
  just a suggested package.

- Now requires **future** (\>= 1.80.0). Removed the tests’ version
  checks and skips for earlier **future** versions, which are no longer
  needed.

## Version 1.0.0

CRAN release: 2026-07-15

### Significant Changes

- Changed the package license to permissive Apache License (\>= 2).

### New Features

- Add logical R option `future.tests.devel`, which can be set by
  environment variable `R_FUTURE_TESTS_DEVEL`. This controls whether
  tests with a `"devel"` (“under development”) tag will be included.

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  reports on **future** version.

### Test Updates

- Add tests for `cancel()`.

- Assert that `plan()` accepts argument `interrupts`.

- Remove tests on `future(..., earlySignal = FALSE/TRUE)`, because that
  is about to be deprecated in the **future** package.

- Relax assertions in test of `resolved()` with lazy futures.

### Bug Fixes

- Tests on `plan()` adjusting argument `workers` were not skipped if the
  plan tested already sets argument `workers` to a fixed value,
  e.g. `plan(cluster, workers = cl)`.

## Version 0.9.0

CRAN release: 2025-04-15

### New Features

- Now the test code is displayed if there is a check error.

## Version 0.8.0

CRAN release: 2025-03-31

### New Features

- Now
  [`load_tests()`](https://future.tests.futureverse.org/reference/load_tests.md)
  returns a named list, where the names corresponds to the test titles.

- Now
  `future.tests::check("mirai::daemons(2); plan(future.mirai::mirai_cluster)")`
  works.

### Test Updates

- Remove `plan()` test on legacy `constant` backend.

## Version 0.7.0

CRAN release: 2023-05-22

### Bug Fixes

- Tests asserting correctness of `nbrOfWorkers()` could produce an
  “invalid format ‘%d’; use format %f, %e, %g or %a for numeric objects”
  error when trying to produce an assertion error on `nbrOfWorkers()`
  having an incorrect value. This could happen if `nbrOfWorkers()`
  returned a non-integer value, e.g. `+Inf`.

- Test asserting that the `workers` argument can be a function would not
  always work if testing with a hardcoded number of workers according to
  `plan()`.

- Test asserting that the `workers` argument can be a function would not
  work if the backend’s default value was non-numeric, e.g. the
  `cluster` backend defaults to the character vector
  [`parallelly::availableWorkers()`](https://parallelly.futureverse.org/reference/availableWorkers.html).

- Test asserting that lazy futures would be automatically launched and
  resolved relied on a legacy version of the Future API, where calling
  `resolved()` on a lazy future could leave it in a lazy state, which is
  no longer correct. A lazy future will always be launched if one calls
  `resolved()` on it.

- Test asserting that the **ff** package worked across multiple futures
  assumed that the package is loaded automatically by the future, which
  it is not. The could cause the test to fail for some future backends.

## Version 0.6.0

CRAN release: 2023-03-11

### New Features

- Now tests can be formally skipped by calling
  [`future.tests::skip_test()`](https://future.tests.futureverse.org/reference/skip_test.md)
  from within the test. Skipped tests are counted and reported in the
  summary.

- Now
  [`check_plan()`](https://future.tests.futureverse.org/reference/check_plan.md)
  outputs the reason for a test being skipped.

- Now
  [`check_plan()`](https://future.tests.futureverse.org/reference/check_plan.md)
  outputs also the error message, error class, the call, and any
  standard output, whenever there is a test error.

- Now
  [`check_plan()`](https://future.tests.futureverse.org/reference/check_plan.md)
  outputs also the test iteration index.

- Added `Rscript -e future.tests::check --version`.

### Bug Fixes

- Some tests assume that the future strategy tested has a `workers`
  argument, which is not true for all future backends. For example,
  ‘sequential’ does not take argument `workers`. Previously, we avoided
  this problem by only testing if the evaluator inherited
  `multiprocess`, but that is not sufficient, e.g. upcoming
  `future.redis::redis` inherits `multiprocess`, but still does not have
  a `workers` argument. Now we check for the `workers` argument instead.

## Version 0.5.0

CRAN release: 2022-12-16

### Tests Updates

- Assert that none of `future()`, `run()`, `result()` and `value()`
  update the RNG state.

## Version 0.4.0

CRAN release: 2022-11-22

### Tests Updates

- Assert that `rm(a)` in a future expression only removes a local
  variable `a`, but never a global variable `a`.

- Assert that packages **data.table** and **ff** are not affected when a
  future resets the R options on the worker when resolved.

- Assert that a global that is a copy of a non-exported package object
  (e.g. `utils:::str2logical()`) is not dropped because it belongs to a
  package namespace.

- Assert that `...` can be exported as a global to a future, and used
  as-is inside a function that does *not* have `...` arguments.

### New Features

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  and
  [`check_plan()`](https://future.tests.futureverse.org/reference/check_plan.md)
  gained argument `local`, which is passed down to
  [`run_test()`](https://future.tests.futureverse.org/reference/run_test.md).

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  gained argument `envir`, which is passed down to
  [`run_test()`](https://future.tests.futureverse.org/reference/run_test.md).

### Bug Fixes

- The TestResult class did not record whether the test was evaluated in
  a local environment or not.

- A too strict internal assertion would give
  `Error in evaluate_expr(test$expr, envir = envir, local = FALSE, output = output, : identical(Sys.getenv(), old$envvars) is not TRUE`
  for R 4.2.x and R-devel on MS Windows. This was because it is not
  possible to remove environment variables on MS Windows; they can only
  be set to an empty value.

## Version 0.3.0

CRAN release: 2021-10-10

### Tests Updates

- Assert that `future()` doesn’t change the RNG kind.

- Assert that `future(..., conditions = character(0L))` muffles all
  conditions.

### New Features

- For robustness, using explicit `stringsAsFactors = FALSE` internally.

- [`evaluate_expr()`](https://future.tests.futureverse.org/reference/evaluate_expr.md),
  which is used for running all tests, now reset options, environment
  variables, the RNG kind, and the random seed afterward to what it was
  before being called.

- Added package vignettes.

### Bug Fixes

- Tests on `resolve()` would use deprecated argument `value`.

## Version 0.2.1

CRAN release: 2020-03-20

### CRAN Re-submission Requests

- Update the package description to use single quotes.

- Add example to
  [`check()`](https://future.tests.futureverse.org/reference/check.md).

## Version 0.2.0

- First version released on CRAN.

## Version 0.1.1

### Bug Fixes

- Assert that `resolved()` will launch lazy futures.

## Version 0.1.0

### New Features

- In non-interactive mode,
  [`check()`](https://future.tests.futureverse.org/reference/check.md)
  will quit R with an exit code that reflects whether all tests
  passed (0) or not (1).

- [`check()`](https://future.tests.futureverse.org/reference/check.md)
  gained arguments so that it can be easily called from R too.

## Version 0.0.0-9000

- Created package stub.

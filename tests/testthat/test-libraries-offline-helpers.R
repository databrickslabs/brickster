test_that("wait_for_lib_installs follows pending and resolving libraries until completion", {
  state <- new.env(parent = emptyenv())
  state$reads <- 0L
  local_mocked_bindings(
    db_libs_cluster_status = function(...) {
      state$reads <- state$reads + 1L
      status <- c("PENDING", "RESOLVING", "INSTALLING", "INSTALLED")[[state$reads]]
      list(library_statuses = list(list(status = status), list(status = "SKIPPED")))
    },
    .package = "brickster"
  )
  expect_null(wait_for_lib_installs("abc", 0))
  expect_identical(state$reads, 4L)
})

test_that("wait_for_lib_installs retains failure and warning behavior", {
  state <- new.env(parent = emptyenv())
  state$reads <- 0L
  local_mocked_bindings(
    db_libs_cluster_status = function(...) {
      state$reads <- state$reads + 1L
      status <- if (state$reads < 3L) "INSTALLING" else "INSTALLED"
      list(library_statuses = list(list(status = "FAILED"), list(status = status)))
    },
    .package = "brickster"
  )
  expect_error(wait_for_lib_installs("abc", 0), "failed to install")
  expect_identical(state$reads, 1L)
  expect_warning(wait_for_lib_installs("abc", 0, allow_failures = TRUE), "Failed to install")
  expect_identical(state$reads, 3L)
})

test_that("wait_for_lib_installs reports pending libraries when the deadline expires", {
  state <- new.env(parent = emptyenv())
  state$time <- 0
  local_mocked_bindings(
    db_poll_time = function() state$time,
    db_libs_cluster_status = function(...) {
      state$time <- state$time + 2
      list(library_statuses = list(list(status = "RESOLVING")))
    },
    .package = "brickster"
  )
  expect_error(wait_for_lib_installs("abc", 0, poll_timeout = 1), "Timed out.*abc.*RESOLVING")
})

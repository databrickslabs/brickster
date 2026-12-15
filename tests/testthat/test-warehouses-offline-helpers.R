test_that("get_and_start_warehouse starts stopped warehouses", {
  state <- new.env(parent = emptyenv())
  state$idx <- 0L
  state$start_calls <- 0L
  states <- list(
    list(state = "STOPPED"),
    list(state = "STARTING"),
    list(state = "RUNNING")
  )

  local_mocked_bindings(
    db_sql_warehouse_get = function(...) {
      state$idx <- state$idx + 1L
      states[[state$idx]]
    },
    db_sql_warehouse_start = function(...) {
      state$start_calls <- state$start_calls + 1L
      list()
    },
    .package = "brickster"
  )

  out <- get_and_start_warehouse(id = "wh-1", polling_interval = 0)
  expect_identical(state$start_calls, 1L)
  expect_identical(state$idx, 3L)
  expect_identical(out$state, "RUNNING")
})

test_that("get_and_start_warehouse allows a delayed start without starting twice", {
  state <- new.env(parent = emptyenv())
  state$reads <- 0L
  state$starts <- 0L
  local_mocked_bindings(
    db_sql_warehouse_get = function(...) {
      state$reads <- state$reads + 1L
      list(state = c("STOPPED", "STOPPED", "RUNNING")[[state$reads]])
    },
    db_sql_warehouse_start = function(...) state$starts <- state$starts + 1L,
    .package = "brickster"
  )
  out <- get_and_start_warehouse("wh", polling_interval = 0, poll_timeout = Inf)
  expect_identical(out$state, "RUNNING")
  expect_identical(state$starts, 1L)
})

test_that("get_and_start_warehouse stops on a failed start", {
  state <- new.env(parent = emptyenv())
  state$reads <- 0L
  local_mocked_bindings(
    db_sql_warehouse_get = function(...) {
      state$reads <- state$reads + 1L
      list(state = c("STARTING", "STOPPED")[[state$reads]])
    },
    db_sql_warehouse_start = function(...) stop("unexpected start"),
    .package = "brickster"
  )
  expect_error(get_and_start_warehouse("wh-failed", 0), "wh-failed.*STOPPED")
  expect_identical(state$reads, 2L)
})

test_that("unavailable warehouses never receive a start request", {
  local_mocked_bindings(
    db_sql_warehouse_get = function(id, ...) list(state = id),
    db_sql_warehouse_start = function(...) stop("unexpected start"),
    .package = "brickster"
  )
  purrr::walk(c("DELETING", "DELETED", "STOPPING", "UNKNOWN"), function(state) {
    expect_error(get_and_start_warehouse(state, 0), "could not start")
  })
})

test_that("polling sleeps only until the deadline and reports the last state", {
  state <- new.env(parent = emptyenv())
  state$time <- 0
  state$reads <- 0L
  local_mocked_bindings(
    Sys.sleep = function(time) state$time <- state$time + time,
    .package = "base"
  )
  local_mocked_bindings(
    db_poll_time = function() state$time,
    db_sql_warehouse_get = function(...) {
      state$reads <- state$reads + 1L
      list(state = "STARTING")
    },
    .package = "brickster"
  )
  expect_error(get_and_start_warehouse("wh", polling_interval = 5, poll_timeout = 7),
               "Timed out.*wh.*STARTING")
  expect_equal(state$time, 7)
  expect_identical(state$reads, 2L)
})

test_that("polling options are validated before looking up compute", {
  local_mocked_bindings(
    db_sql_warehouse_get = function(...) stop("unexpected lookup"),
    .package = "brickster"
  )
  purrr::walk(list(NA_real_, NaN, -1, -Inf, 1:2, NULL, "5"), function(x) {
    expect_error(get_and_start_warehouse("wh", polling_interval = x), "polling_interval")
    expect_error(get_and_start_warehouse("wh", poll_timeout = x), "poll_timeout")
  })
  expect_error(get_and_start_warehouse("wh", poll_timeout = 0), "poll_timeout")
  expect_error(get_and_start_warehouse("wh", polling_interval = Inf), "polling_interval")
})

test_that("get_and_start_warehouse skips already running warehouses", {
  state <- new.env(parent = emptyenv())
  state$start_calls <- 0L

  local_mocked_bindings(
    db_sql_warehouse_get = function(...) list(state = "RUNNING"),
    db_sql_warehouse_start = function(...) {
      state$start_calls <- state$start_calls + 1L
      list()
    },
    .package = "brickster"
  )

  out_running <- get_and_start_warehouse(id = "wh-2", polling_interval = 0)
  expect_identical(out_running$state, "RUNNING")
  expect_identical(state$start_calls, 0L)
})

test_that("warehouse get/list responses add print classes without changing list access", {
  withr::local_envvar(c(
    "DATABRICKS_HOST" = "http://mock_host",
    "DATABRICKS_TOKEN" = "mock_token"
  ))

  local_mocked_bindings(
    db_request = function(...) {
      args <- list(...)
      structure(list(endpoint = args$endpoint), class = "httr2_request")
    },
    db_perform_request = function(req) {
      if (identical(req$endpoint, "sql/warehouses")) {
        return(list(
          warehouses = list(
            list(
              id = "wh-1",
              name = "warehouse-a",
              state = "RUNNING",
              cluster_size = "2X-Small",
              num_clusters = 1,
              min_num_clusters = 1,
              max_num_clusters = 1,
              warehouse_type = "PRO"
            ),
            list(
              id = "wh-2",
              name = "warehouse-b",
              state = "STOPPED",
              cluster_size = "Small",
              num_clusters = 2,
              min_num_clusters = 1,
              max_num_clusters = 3,
              warehouse_type = "CLASSIC"
            )
          )
        ))
      }

      if (identical(req$endpoint, "sql/warehouses/wh-1")) {
        return(list(
          id = "wh-1",
          name = "warehouse-a",
          state = "RUNNING",
          cluster_size = "2X-Small",
          num_clusters = 1,
          min_num_clusters = 1,
          max_num_clusters = 1,
          warehouse_type = "PRO"
        ))
      }

      cli::cli_abort("Unexpected endpoint in test mock: {req$endpoint}")
    },
    .package = "brickster"
  )

  warehouse <- db_sql_warehouse_get(id = "wh-1", perform_request = TRUE)
  warehouses <- db_sql_warehouse_list(perform_request = TRUE)

  expect_type(warehouse, "list")
  expect_s3_class(warehouse, c("db_sql_warehouse", "list"))
  expect_identical(warehouse$id, "wh-1")

  expect_type(warehouses, "list")
  expect_s3_class(warehouses, c("db_sql_warehouse_list", "list"))
  expect_s3_class(warehouses[[1]], c("db_sql_warehouse", "list"))
  expect_identical(warehouses[[2]]$id, "wh-2")

  warehouse_print <- cli::ansi_strip(paste(capture.output(print(warehouse)), collapse = "\n"))
  warehouses_print <- cli::ansi_strip(paste(capture.output(print(warehouses)), collapse = "\n"))

  expect_true(grepl("warehouse wh-1", warehouse_print, fixed = TRUE))
  expect_true(grepl("\n  warehouse-a\n", warehouse_print, fixed = TRUE))
  expect_true(grepl("\n  Type: Pro\n", warehouse_print, fixed = TRUE))
  expect_true(grepl("\n  Size: 2X-Small [1/1]\n", warehouse_print, fixed = TRUE))
  expect_true(grepl("[[1]]", warehouses_print, fixed = TRUE))
  expect_true(grepl("warehouse wh-1", warehouses_print, fixed = TRUE))
  expect_true(grepl("warehouse wh-2", warehouses_print, fixed = TRUE))
  expect_true(grepl("\n  Type: Classic\n", warehouses_print, fixed = TRUE))
  expect_true(grepl("\n  Size: Small [2/1-3]\n", warehouses_print, fixed = TRUE))
})

test_that("warehouse print shows type as Serverless, Pro, or Classic", {
  warehouse_serverless <- structure(
    list(
      id = "wh-s",
      name = "warehouse-serverless",
      state = "RUNNING",
      cluster_size = "Small",
      num_clusters = 1,
      min_num_clusters = 1,
      max_num_clusters = 1,
      warehouse_type = "PRO",
      enable_serverless_compute = TRUE
    ),
    class = c("db_sql_warehouse", "list")
  )

  warehouse_pro <- structure(
    list(
      id = "wh-p",
      name = "warehouse-pro",
      state = "RUNNING",
      cluster_size = "Small",
      num_clusters = 1,
      min_num_clusters = 1,
      max_num_clusters = 1,
      warehouse_type = "PRO",
      enable_serverless_compute = FALSE
    ),
    class = c("db_sql_warehouse", "list")
  )

  warehouse_classic <- structure(
    list(
      id = "wh-c",
      name = "warehouse-classic",
      state = "RUNNING",
      cluster_size = "Small",
      num_clusters = 1,
      min_num_clusters = 1,
      max_num_clusters = 1,
      warehouse_type = "CLASSIC",
      enable_serverless_compute = FALSE
    ),
    class = c("db_sql_warehouse", "list")
  )

  serverless_print <- cli::ansi_strip(
    paste(capture.output(print(warehouse_serverless)), collapse = "\n")
  )
  pro_print <- cli::ansi_strip(
    paste(capture.output(print(warehouse_pro)), collapse = "\n")
  )
  classic_print <- cli::ansi_strip(
    paste(capture.output(print(warehouse_classic)), collapse = "\n")
  )

  expect_true(grepl("\n  Type: Serverless\n", serverless_print, fixed = TRUE))
  expect_true(grepl("\n  Type: Pro\n", pro_print, fixed = TRUE))
  expect_true(grepl("\n  Type: Classic\n", classic_print, fixed = TRUE))
  expect_true(grepl("\n  Size: Small [1/1]\n", serverless_print, fixed = TRUE))
  expect_true(grepl("\n  Size: Small [1/1]\n", pro_print, fixed = TRUE))
  expect_true(grepl("\n  Size: Small [1/1]\n", classic_print, fixed = TRUE))
})

test_that("a configured warehouse is never provisioned or deleted by the test suite", {
  withr::local_envvar(c(DATABRICKS_WAREHOUSE_ID = "provided"))
  local_mocked_bindings(
    db_sql_warehouse_create = function(...) stop("unexpected warehouse creation"),
    get_and_start_warehouse = function(...) stop("unexpected warehouse startup"),
    db_sql_warehouse_delete = function(...) stop("unexpected warehouse deletion"),
    .package = "brickster"
  )
  run <- function() local_test_warehouse(.env = environment())
  expect_identical(run(), "provided")
})

test_that("tests reuse an owned warehouse and delete it once at teardown", {
  withr::local_envvar(c(DATABRICKS_WAREHOUSE_ID = NA))
  state <- new.env(parent = emptyenv())
  state$calls <- character()
  local_mocked_bindings(
    db_sql_warehouse_create = function(...) {
      state$calls <- c(state$calls, "create")
      list(id = "owned")
    },
    get_and_start_warehouse = function(id) state$calls <- c(state$calls, paste("start", id)),
    db_sql_warehouse_delete = function(id) state$calls <- c(state$calls, paste("delete", id)),
    .package = "brickster"
  )
  run <- function() {
    expect_identical(local_test_warehouse(.env = environment()), "owned")
    expect_identical(local_test_warehouse(.env = environment()), "owned")
    expect_identical(state$calls, c("create", "start owned"))
  }
  run()
  expect_identical(state$calls, c("create", "start owned", "delete owned"))
})

test_that("an owned test warehouse is cleaned up even if startup fails", {
  withr::local_envvar(c(DATABRICKS_WAREHOUSE_ID = NA))
  state <- new.env(parent = emptyenv())
  local_mocked_bindings(
    db_sql_warehouse_create = function(...) list(id = "created"),
    get_and_start_warehouse = function(id) stop("warehouse failed to start"),
    db_sql_warehouse_delete = function(id) state$deleted <- id,
    .package = "brickster"
  )
  run <- function() local_test_warehouse(.env = environment())
  expect_error(run(), "warehouse failed to start")
  expect_identical(state$deleted, "created")
})

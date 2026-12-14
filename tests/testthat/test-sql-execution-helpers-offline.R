test_that("db_sql_query submits query tags once and retains polling and results", {
  state <- new.env(parent = emptyenv())
  state$requests <- list()
  response <- make_inline_test_result()$response
  response$manifest$total_row_count <- 2L
  response$result$next_chunk_index <- NULL
  local_mocked_bindings(
    db_perform_request = function(req, ...) {
      state$requests[[length(state$requests) + 1L]] <- req
      if (req$method == "POST") {
        return(list(statement_id = "stmt-inline", status = list(state = "PENDING")))
      }
      response
    },
    .package = "brickster"
  )

  out <- db_sql_query(
    "wh-1", "SELECT id, label FROM example", query_tags = list(team = "informatics"),
    disposition = "INLINE", host = "mock.test", token = "mock-token",
    show_progress = FALSE
  )
  expect_identical(out$id, c("0", "1"))
  expect_length(state$requests, 2L)
  expect_identical(state$requests[[1]]$body$data$query_tags,
    list(list(key = "team", value = "informatics")))
  expect_identical(state$requests[[2]]$method, "GET")
  expect_match(state$requests[[2]]$url, "/statements/stmt-inline$")
  expect_null(state$requests[[2]]$body)

  expect_error(
    db_sql_query("wh-1", "SELECT 1", query_tags = list(team = 1), show_progress = FALSE),
    "query_tags"
  )
  expect_length(state$requests, 2L)
})

test_that("db_sql_query returns typed empty results from manifest schema", {
  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) {
      list(
        statement_id = "stmt-1",
        manifest = list(
          total_row_count = 0,
          schema = list(columns = list(
            list(name = "id", type_name = "INT"),
            list(name = "name", type_name = "STRING"),
            list(name = "created_at", type_name = "TIMESTAMP")
          ))
        ),
        result = list()
      )
    },
    .package = "brickster"
  )

  out <- db_sql_query(
    warehouse_id = "wh-1",
    statement = "SELECT 1",
    show_progress = FALSE
  )

  expect_s3_class(out, "tbl_df")
  expect_identical(nrow(out), 0L)
  expect_identical(names(out), c("id", "name", "created_at"))
  expect_type(out$id, "integer")
  expect_type(out$name, "character")
  expect_s3_class(out$created_at, "POSIXct")
})

test_that("zero-row schemas combine with Arrow timestamps and nested columns", {
  skip_if_not_installed("arrow")
  fields <- c("instant", "bytes", "values", "keys", "record")
  types <- c("TIMESTAMP_NTZ", "BINARY", "ARRAY", "MAP", "STRUCT")
  response <- list(
    manifest = list(
      format = "ARROW_STREAM", total_row_count = 1L,
      schema = list(columns = purrr::map2(fields, types, function(name, type) {
        list(name = name, type_name = type)
      }))
    )
  )
  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) response,
    db_sql_fetch_external = function(...) stop("unexpected chunk download"),
    .package = "brickster"
  )
  empty <- db_sql_query("wh", "SELECT * FROM t", row_limit = 0, show_progress = FALSE)
  expect_identical(names(empty), fields)
  expect_s3_class(empty$instant, "POSIXct")
  page <- tibble::as_tibble(arrow::Table$create(
    instant = as.POSIXct("2026-01-02", tz = "UTC"),
    bytes = list(as.raw(c(0, 255))), values = list(1:2), keys = list("x"),
    record = data.frame(id = 1L)
  ))
  rows <- purrr::list_rbind(list(empty, page))
  expect_equal(rows, page, ignore_attr = TRUE)
})

test_that("inline data identifies the result format when it is absent from the manifest", {
  response <- make_inline_test_result()$response
  response$manifest$format <- NULL
  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) response,
    db_sql_fetch_external = function(...) stop("unexpected external download"),
    .package = "brickster"
  )

  query <- function(n) {
    db_sql_query("wh", "SELECT id, label FROM t", disposition = "INLINE", row_limit = n,
                 show_progress = FALSE)
  }
  expect_identical(query(0), tibble::tibble(id = character(), label = character()))
  expect_identical(query(1), tibble::tibble(id = "0", label = NA_character_))
})

purrr::walk(
  list(
    list(limit = NULL, ids = as.character(0:5), chunks = c(1L, 2L)),
    list(limit = 1L, ids = "0", chunks = integer()),
    list(limit = 2L, ids = c("0", "1"), chunks = integer()),
    list(limit = 3L, ids = c("0", "1", "2"), chunks = 1L),
    list(limit = 4L, ids = as.character(0:3), chunks = 1L),
    list(limit = 6L, ids = as.character(0:5), chunks = c(1L, 2L)),
    list(limit = 8L, ids = as.character(0:5), chunks = c(1L, 2L))
  ),
  function(case) {
    limit_label <- if (is.null(case$limit)) "all rows" else case$limit
    test_that(paste("INLINE query fetches ordered chunks for limit", limit_label), {
      fixture <- make_inline_test_result()
      state <- new.env(parent = emptyenv())
      state$chunks <- integer()

      local_mocked_bindings(
        db_sql_exec_and_wait = function(...) fixture$response,
        db_perform_request = function(req, ...) {
          index <- as.integer(sub(".*/chunks/", "", req$url))
          state$chunks <- c(state$chunks, index)
          expect_identical(req$method, "GET")
          expect_identical(
            req$url,
            paste0("https://inline.test/api/2.0/sql/statements/stmt-inline/result/chunks/", index)
          )
          expect_identical(httr2::req_get_headers(req, "reveal")$Authorization, "Bearer inline-token")
          expect_equal(req$options$timeout_ms, 17000)
          fixture$chunks[[index + 1L]]
        },
        .package = "brickster"
      )

      out <- db_sql_query(
        warehouse_id = "wh-inline",
        statement = "SELECT id, label FROM example",
        disposition = "INLINE",
        row_limit = case$limit,
        fetch_timeout = 17,
        host = "inline.test",
        token = "inline-token",
        show_progress = FALSE
      )

      expect_s3_class(out, "tbl_df")
      expect_identical(out$id, case$ids)
      expect_identical(
        out$label,
        c(NA, NA, "two", "three", NA, "five")[seq_along(case$ids)]
      )
      expect_identical(state$chunks, case$chunks)
    })
  }
)

test_that("single-chunk INLINE results require no additional requests", {
  fixture <- make_inline_test_result()
  fixture$response$manifest$total_chunk_count <- 1L
  fixture$response$manifest$total_row_count <- 2L
  fixture$response$manifest$chunks <- fixture$response$manifest$chunks[1]
  fixture$response$result$next_chunk_index <- NULL

  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) fixture$response,
    db_perform_request = function(...) stop("unexpected chunk request"),
    .package = "brickster"
  )

  out <- db_sql_query("wh-inline", "SELECT 1", disposition = "INLINE", show_progress = FALSE)
  expect_identical(out$id, c("0", "1"))
  expect_identical(out$label, rep(NA_character_, 2))
})

test_that("empty INLINE results retain schema without fetching chunks", {
  fixture <- make_inline_test_result()
  fixture$response$manifest$total_chunk_count <- 0L
  fixture$response$manifest$total_row_count <- 0L
  fixture$response$manifest$chunks <- list()
  fixture$response$result <- list()

  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) fixture$response,
    db_perform_request = function(...) stop("unexpected chunk request"),
    .package = "brickster"
  )

  out <- db_sql_query("wh-inline", "SELECT 1 WHERE FALSE", disposition = "INLINE", show_progress = FALSE)
  expect_identical(out, tibble::tibble(id = character(), label = character()))
})

test_that("INLINE chunk request failures propagate instead of returning partial rows", {
  fixture <- make_inline_test_result()

  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) fixture$response,
    db_perform_request = function(...) stop("chunk retrieval failed"),
    .package = "brickster"
  )

  expect_error(
    db_sql_query(
      "wh-inline", "SELECT 1", disposition = "INLINE",
      host = "inline.test", token = "inline-token", show_progress = FALSE
    ),
    "chunk retrieval failed"
  )
})

test_that("INLINE results fail when fetched rows do not satisfy the manifest", {
  fixture <- make_inline_test_result()
  fixture$chunks[[3]]$data_array <- list(list("4", NULL))

  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) fixture$response,
    db_perform_request = function(req, ...) {
      index <- as.integer(sub(".*/chunks/", "", req$url))
      fixture$chunks[[index + 1L]]
    },
    .package = "brickster"
  )

  expect_error(
    db_sql_query(
      "wh-inline", "SELECT 1", disposition = "INLINE", fetch_timeout = NULL,
      host = "inline.test", token = "inline-token", show_progress = FALSE
    ),
    "Received 5 INLINE result rows, but expected 6"
  )
})

test_that("a single external link downloads IPC data without another link request", {
  response <- make_external_test_result()
  response$manifest$total_chunk_count <- 1L
  response$manifest$total_row_count <- 2L
  response$manifest$chunks <- response$manifest$chunks[1]
  local_mocked_bindings(
    db_sql_exec_and_wait = function(...) response,
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform = function(req, ...) {
      expect_identical(req$url, "https://files.test/0")
      expect_equal(req$options$timeout_ms, 17000)
      expect_null(req$headers$Authorization)
      ipc_response(0L)
    },
    req_perform_parallel = function(...) stop("unexpected chunk lookup"),
    .package = "httr2"
  )

  out <- db_sql_query("wh-3", "SELECT id FROM t", fetch_timeout = 17, show_progress = FALSE)
  expect_identical(out, tibble::tibble(id = 0:1))
})

test_that("external results with fewer rows than promised raise an error", {
  response <- make_external_test_result()
  response$manifest$total_chunk_count <- 1L
  response$manifest$total_row_count <- 3L
  response$manifest$chunks <- NULL
  local_mocked_bindings(req_perform = function(...) ipc_response(0L), .package = "httr2")
  expect_error(
    db_sql_fetch_results(response, show_progress = FALSE),
    "Received 2 external result rows, but expected 3"
  )
})

purrr::walk(c("missing", "expired"), function(reason) {
  test_that(paste("the first chunk gets a fresh link if its link is", reason), {
    response <- make_external_test_result()
    if (reason == "missing") {
      response$result <- NULL
    } else {
      response$result$external_links[[1L]] <- list(
        expiration = "2000-01-01T00:00:00.000Z", external_link = "https://files.test/expired"
      )
    }
    state <- new.env(parent = emptyenv())
    state$urls <- character()
    local_mocked_bindings(
      req_perform = function(req, ...) {
        state$urls <- c(state$urls, req$url)
        external_chunk_response(req)
      },
      req_perform_parallel = function(...) stop("unexpected parallel download"),
      .package = "httr2"
    )
    out <- db_sql_fetch_results(
      response, row_limit = 1, host = "mock.test", token = "token", show_progress = FALSE
    )
    expect_identical(out, tibble::tibble(id = 0L))
    expect_length(state$urls, 2L)
    expect_match(state$urls[[1L]], "/result/chunks/0$")
    expect_identical(state$urls[[2L]], "https://files.test/0")
  })
})

test_that("db_sql_exec_poll_for_success returns on success", {
  state <- new.env(parent = emptyenv())
  state$idx <- 0L
  states <- c("PENDING", "RUNNING", "SUCCEEDED")

  local_mocked_bindings(
    db_sql_exec_status = function(...) {
      state$idx <- state$idx + 1L
      list(status = list(state = states[[state$idx]]))
    },
    .package = "brickster"
  )

  out <- db_sql_exec_poll_for_success(
    statement_id = "stmt-1",
    interval = 0,
    show_progress = FALSE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_identical(out$status$state, "SUCCEEDED")
  expect_identical(state$idx, 3L)
})

test_that("asynchronous polling starts promptly and backs off to the configured interval", {
  state <- new.env(parent = emptyenv())
  state$delays <- numeric()
  local_mocked_bindings(
    Sys.sleep = function(time) state$delays <- c(state$delays, time),
    .package = "base"
  )
  local_mocked_bindings(
    db_sql_exec_status = function(...) {
      status <- if (length(state$delays) < 6L) "RUNNING" else "SUCCEEDED"
      list(status = list(state = status))
    },
    .package = "brickster"
  )
  db_sql_exec_poll_for_success("stmt", show_progress = FALSE)
  expect_equal(state$delays, c(0.1, 0.2, 0.4, 0.8, 1, 1))
})

test_that("db_sql_exec_poll_for_success surfaces failures", {
  local_mocked_bindings(
    db_sql_exec_status = function(...) {
      list(status = list(state = "FAILED", error = list(message = "detailed failure")))
    },
    .package = "brickster"
  )

  expect_error(
    db_sql_exec_poll_for_success(
      statement_id = "stmt-2",
      interval = 0,
      show_progress = FALSE
    ),
    "detailed failure"
  )
})

test_that("partial downloads group only the chunks covered by known offsets", {
  response <- make_external_test_result()
  local_mocked_bindings(
    db_sql_fetch_external = function(resp, indices, ...) {
      expect_identical(indices, 0:1)
      purrr::map(indices, ipc_response)
    },
    .package = "brickster"
  )
  out <- db_sql_fetch_results(response, row_limit = 3L, show_progress = FALSE)
  expect_identical(out$id, 0:2)
})

test_that("complete downloads stay parallel without offsets and preserve Arrow row order", {
  skip_if_not_installed("arrow")
  response <- make_external_test_result()
  response$manifest$chunks <- NULL
  local_mocked_bindings(
    req_perform_parallel = function(reqs, max_active, progress, ...) {
      if (startsWith(reqs[[1]]$url, "https://files.test/")) {
        expect_equal(max_active, 12)
        expect_false(progress)
        expect_identical(purrr::map_chr(reqs, "url"), paste0("https://files.test/", 0:2))
      } else {
        expect_equal(max_active, 3)
        expect_identical(purrr::map_chr(reqs, \(req) fs::path_file(req$url)), c("1", "2"))
      }
      purrr::map(reqs, external_chunk_response)
    },
    .package = "httr2"
  )
  out <- db_sql_fetch_results(
    response, host = "mock.test", token = "token", max_active_connections = 12,
    return_arrow = TRUE, show_progress = FALSE
  )
  expect_s3_class(out, "Table")
  expect_identical(as.data.frame(out)$id, 0:5)
})

test_that("a limited Arrow table can span chunks without offsets", {
  skip_if_not_installed("arrow")
  response <- make_external_test_result()
  response$manifest$chunks <- NULL
  local_mocked_bindings(
    db_sql_fetch_external = function(resp, indices, ...) {
      expect_length(indices, 1L)
      expect_true(indices < 2L)
      purrr::map(indices, ipc_response)
    },
    .package = "brickster"
  )
  out <- db_sql_fetch_results(response, return_arrow = TRUE, row_limit = 3L, show_progress = FALSE)
  expect_s3_class(out, "Table")
  expect_identical(as.data.frame(out)$id, 0:2)
})

test_that("the nanoarrow fallback reads external chunks in order", {
  data <- purrr::map(0:2, ipc_response)
  installed <- rlang::is_installed
  local_mocked_bindings(
    is_installed = function(pkg, ...) !identical(pkg, "arrow") && installed(pkg, ...),
    .package = "rlang"
  )
  expect_identical(db_sql_read_chunks(data, return_arrow = TRUE), tibble::tibble(id = 0:5))
})

test_that("immediate and polled SQL failures preserve literal server messages", {
  state <- new.env(parent = emptyenv())
  state$failure <- list(state = "FAILED", error = list(message = "Unknown column {missing_col}"))
  local_mocked_bindings(
    db_sql_exec_query = function(statement, ...) {
      status <- if (statement == "pending") list(state = "PENDING") else state$failure
      list(statement_id = "stmt-1", status = status)
    },
    db_sql_exec_status = function(...) list(status = state$failure),
    .package = "brickster"
  )

  purrr::walk(c("failed", "pending"), function(statement) {
    expect_error(
      db_sql_query("wh", statement, show_progress = FALSE),
      "Unknown column {missing_col}", fixed = TRUE
    )
  })
  purrr::walk(c("CANCELED", "CLOSED", "FAILED"), function(status) {
    state$failure <- list(state = status)
    expect_error(db_sql_query("wh", "query", show_progress = FALSE), status)
  })
  state$failure <- list()
  expect_error(db_sql_query("wh", "pending", show_progress = FALSE), "unknown")
  expect_error(db_sql_query("wh", "query", show_progress = FALSE), "unknown")
})

test_that("SQL polling stops at the deadline without an extra status request", {
  state <- new.env(parent = emptyenv())
  state$time <- 0
  state$polls <- 0L
  state$submits <- 0L
  local_mocked_bindings(
    Sys.sleep = function(time) state$time <- state$time + time,
    .package = "base"
  )
  local_mocked_bindings(
    db_poll_time = function() state$time,
    db_sql_exec_query = function(...) {
      state$submits <- state$submits + 1L
      state$time <- state$time + 1
      list(statement_id = "query-1", status = list(state = "PENDING"))
    },
    db_sql_exec_status = function(...) {
      state$polls <- state$polls + 1L
      list(status = list(state = "RUNNING"))
    },
    db_sql_exec_cancel = function(...) stop("unexpected cancellation"),
    .package = "brickster"
  )
  expect_error(
    db_sql_query("warehouse", "SELECT 1", show_progress = FALSE, poll_timeout = 1.15),
    "SQL statement query-1.*RUNNING"
  )
  expect_equal(state$time, 1.15)
  expect_identical(state$polls, 2L)
  expect_identical(state$submits, 1L)
})

test_that("invalid SQL polling limits fail before submitting a statement", {
  local_mocked_bindings(
    db_sql_exec_query = function(...) stop("unexpected SQL submission"),
    .package = "brickster"
  )
  purrr::walk(list(0, -Inf, NA_real_, NaN, TRUE, NULL, c(1, 2), "1"), function(limit) {
    expect_error(db_sql_query("warehouse", "SELECT 1", poll_timeout = limit), "poll_timeout")
  })
})

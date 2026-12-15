test_that("execution context endpoints perform requests when requested", {
  req <- structure(list(), class = "httr2_request")
  state <- new.env(parent = emptyenv())
  state$endpoint <- NULL

  local_mocked_bindings(
    db_request = function(endpoint, ...) {
      state$endpoint <- endpoint
      req
    },
    db_perform_request = function(req) {
      switch(
        state$endpoint,
        "contexts/create" = list(id = "ctx-1"),
        "contexts/destroy" = list(status = "ok"),
        "contexts/status" = list(status = "running"),
        "commands/status" = list(status = "Finished"),
        "commands/cancel" = list(cancelled = TRUE),
        list()
      )
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_url_query = function(req, ...) req,
    .package = "httr2"
  )

  expect_identical(
    db_context_create(
      cluster_id = "c-1",
      language = "python",
      host = "mock_host",
      token = "mock_token",
      perform_request = TRUE
    )$id,
    "ctx-1"
  )

  expect_identical(
    db_context_destroy(
      cluster_id = "c-1",
      context_id = "ctx-1",
      host = "mock_host",
      token = "mock_token",
      perform_request = TRUE
    )$status,
    "ok"
  )

  expect_identical(
    db_context_status(
      cluster_id = "c-1",
      context_id = "ctx-1",
      host = "mock_host",
      token = "mock_token",
      perform_request = TRUE
    )$status,
    "running"
  )

  expect_identical(
    db_context_command_status(
      cluster_id = "c-1",
      context_id = "ctx-1",
      command_id = "cmd-1",
      host = "mock_host",
      token = "mock_token",
      perform_request = TRUE
    )$status,
    "Finished"
  )

  expect_true(
    db_context_command_cancel(
      cluster_id = "c-1",
      context_id = "ctx-1",
      command_id = "cmd-1",
      host = "mock_host",
      token = "mock_token",
      perform_request = TRUE
    )$cancelled
  )
})

test_that("db_context_command_run supports command_file and returns command metadata", {
  tmp <- tempfile(fileext = ".py")
  writeLines("print(1)", tmp)

  req <- structure(list(), class = "httr2_request")

  local_mocked_bindings(
    db_request = function(...) req,
    db_perform_request = function(req) list(id = "cmd-123"),
    .package = "brickster"
  )
  local_mocked_bindings(
    form_file = function(path) paste0("FORM::", basename(path)),
    .package = "curl"
  )
  local_mocked_bindings(
    req_body_multipart = function(req, ...) req,
    .package = "httr2"
  )

  out <- db_context_command_run(
    cluster_id = "c-1",
    context_id = "ctx-1",
    language = "python",
    command_file = tmp,
    host = "mock_host",
    token = "mock_token",
    perform_request = TRUE
  )

  expect_identical(out$id, "cmd-123")
  expect_identical(out$language, "python")
})

test_that("Python commands return plain text without optional rendering packages", {
  local_mocked_bindings(
    db_context_command_run = function(...) list(id = "cmd-1", language = "python"),
    db_context_command_status = function(...) {
      list(status = "Finished", results = list(resultType = "text", data = "done"))
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    check_installed = function(...) stop("unexpected rendering dependency"),
    .package = "rlang"
  )

  expect_identical(db_context_command_run_and_wait("c", "ctx", command = "print(1)"), "done")
  expect_identical(db_context_command_run_and_wait("c", "ctx", "python", "print(1)"), "done")
  expect_message(
    db_context_command_parse(list(results = list(
      resultType = "error", cause = "Missing {value}", summary = "short summary"
    )), "python"),
    "Missing {value}", fixed = TRUE
  )
})

test_that("db_context_command_run_and_wait polls until done and supports parsed/raw outputs", {
  state <- new.env(parent = emptyenv())
  state$status_calls <- 0L

  local_mocked_bindings(
    Sys.sleep = function(...) NULL,
    .package = "base"
  )
  local_mocked_bindings(
    db_context_command_run = function(...) list(id = "cmd-1", language = "python"),
    db_context_command_status = function(...) {
      state$status_calls <- state$status_calls + 1L
      if (state$status_calls == 1L) {
        return(list(status = "Running", results = list(resultType = "text", data = "wait")))
      }
      list(status = "Finished", results = list(resultType = "text", data = "done"))
    },
    db_context_command_parse = function(x, language) {
      paste("parsed", language, x$status)
    },
    .package = "brickster"
  )

  parsed <- db_context_command_run_and_wait(
    cluster_id = "c-1",
    context_id = "ctx-1",
    language = "python",
    command = "print(1)",
    parse_result = TRUE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_identical(parsed, "parsed python Finished")
  expect_true(state$status_calls >= 2L)

  raw_status <- db_context_command_run_and_wait(
    cluster_id = "c-1",
    context_id = "ctx-1",
    language = "python",
    command = "print(1)",
    parse_result = FALSE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_identical(raw_status$status, "Finished")

  expect_error(
    db_context_command_run_and_wait(
      cluster_id = "c-1",
      context_id = "ctx-1",
      language = "python",
      command = "print(1)",
      parse_result = "no",
      host = "mock_host",
      token = "mock_token"
    ),
    "parse_result"
  )
})

test_that("command cancellation waits for a terminal status and preserves raw responses", {
  state <- new.env(parent = emptyenv())
  state$statuses <- c("Cancelling", "Cancelled", "CANCELLED", "Error")
  local_mocked_bindings(Sys.sleep = function(...) NULL, .package = "base")
  local_mocked_bindings(
    db_context_command_run = function(...) list(id = "cmd", language = "python"),
    db_context_command_status = function(...) {
      status <- state$statuses[[1]]
      state$statuses <- state$statuses[-1]
      list(status = status)
    },
    .package = "brickster"
  )
  expect_error(db_context_command_run_and_wait("c", "ctx", command = "1"), "cancelled")
  expect_identical(
    db_context_command_run_and_wait("c", "ctx", command = "1", parse_result = FALSE),
    list(status = "CANCELLED")
  )
  expect_error(db_context_command_run_and_wait("c", "ctx", command = "1"), "error.*no results")
})

test_that("table results keep the REPL's huxtable formatting", {
  skip_if_not_installed("huxtable")
  state <- new.env(parent = emptyenv())
  local_mocked_bindings(
    print_screen = function(x, ...) state$table <- x,
    .package = "huxtable"
  )
  result <- list(results = list(
    resultType = "table",
    schema = list(list(names = "city"), list(names = "total")),
    data = list(list("Sydney", 12), list("Tokyo", 8))
  ))

  expect_null(db_context_command_parse(result, "python"))
  tbl <- state$table
  expect_s3_class(tbl, "huxtable")
  expect_identical(huxtable::position(tbl), "left")
  expect_true(all(huxtable::font_size(tbl) == 10))
  expect_true(all(huxtable::bottom_border(tbl)$thickness > 0))
  expect_identical(tbl[[1]], c("city", "Sydney", "Tokyo"))
})

test_that("the REPL checks its display packages before starting a cluster", {
  withr::local_options(rlang_interactive = TRUE)
  available <- base::requireNamespace
  local_mocked_bindings(
    requireNamespace = function(package, ...) {
      if (package %in% c("huxtable", "magick", "grid", "htmltools")) {
        return(FALSE)
      }
      available(package, ...)
    },
    .package = "base"
  )
  local_mocked_bindings(
    get_and_start_cluster = function(...) stop("unexpected cluster request"),
    .package = "brickster"
  )

  err <- expect_error(db_repl("c", host = "host", token = "token"), "huxtable")
  expect_match(conditionMessage(err), "magick")
  expect_match(conditionMessage(err), "grid")
  expect_match(conditionMessage(err), "htmltools")
})

test_that("the REPL accepts both Python spellings and sends python to Databricks", {
  state <- new.env(parent = emptyenv())
  withr::local_options(rlang_interactive = TRUE)
  state$lines <- c("1", ":py", "2", ":python", "3")
  state$calls <- character()
  state$closed <- FALSE
  purrr::walk(c("huxtable", "magick", "grid", "htmltools"), skip_if_not_installed)
  local_mocked_bindings(
    readline = function(...) {
      if (!length(state$lines)) stop("end of session")
      line <- state$lines[[1]]
      state$lines <- state$lines[-1]
      line
    },
    .package = "base"
  )
  local_mocked_bindings(
    get_and_start_cluster = function(...) list(state = "RUNNING"),
    db_context_create = function(language, ...) {
      expect_identical(language, "python")
      list(id = "ctx")
    },
    db_context_command_run_and_wait = function(command, language, ...) {
      state$calls <- c(state$calls, paste(language, command))
      NULL
    },
    db_context_destroy = function(...) state$closed <- TRUE,
    .package = "brickster"
  )

  expect_error(
    suppressMessages(db_repl("c", language = "python", host = "host", token = "token")),
    "end of session"
  )
  expect_identical(state$calls, c("python 1", "python 2", "python 3"))
  expect_true(state$closed)
})

test_that("context managers join command lines and use the selected language", {
  local_mocked_bindings(
    get_and_start_cluster = function(...) list(state = "RUNNING"),
    db_context_create = function(language, ...) {
      expect_identical(language, "python")
      list(id = "ctx")
    },
    db_context_command_run_and_wait = function(context_id, command, language, ...) {
      expect_identical(context_id, "ctx")
      list(language, command)
    },
    db_context_destroy = function(context_id, ...) identical(context_id, "ctx"),
    .package = "brickster"
  )
  manager <- suppressMessages(db_context_manager$new("c", "sh", "host", "token"))
  expect_identical(manager$cmd_run(c("pwd", "ls")), list("python", "%%sh\npwd\nls"))
  expect_identical(manager$cmd_run(c("x <- 1", "x"), "r"), list("r", "x <- 1\nx"))
  expect_true(manager$close())
})

test_that("a slow command submission can exhaust the timeout before polling", {
  state <- new.env(parent = emptyenv())
  state$time <- 0
  local_mocked_bindings(
    db_poll_time = function() state$time,
    db_context_command_run = function(...) {
      state$time <- 5
      list(id = "cmd-123", language = "python")
    },
    db_context_command_status = function(...) stop("unexpected status request"),
    .package = "brickster"
  )
  expect_error(
    db_context_command_run_and_wait("c", "ctx", command = "1", poll_timeout = 1),
    "Timed out.*cmd-123.*submitted"
  )
})

test_that("a command timeout reports its ID and does not resubmit or cancel", {
  state <- new.env(parent = emptyenv())
  state$time <- 0
  state$submits <- 0L
  local_mocked_bindings(
    db_poll_time = function() state$time,
    db_context_command_run = function(...) {
      state$submits <- state$submits + 1L
      list(id = "cmd-123", language = "python")
    },
    db_context_command_status = function(...) {
      state$time <- state$time + 5
      list(status = "Queued")
    },
    db_context_command_cancel = function(...) stop("unexpected cancellation"),
    .package = "brickster"
  )
  expect_error(db_context_command_run_and_wait("c", "ctx", command = "1", poll_timeout = 0),
               "poll_timeout")
  expect_error(db_context_command_run_and_wait("c", "ctx", command = "1", poll_timeout = 1),
               "Timed out.*cmd-123.*queued")
  expect_identical(state$submits, 1L)
})

test_that("a terminating cluster cannot create an execution context", {
  local_mocked_bindings(
    get_and_start_cluster = function(...) list(state = "TERMINATING"),
    db_context_create = function(...) stop("unexpected context creation"),
    .package = "brickster"
  )
  expect_error(db_context_manager$new("c", "py", "host", "token"), "TERMINATING")
})

make_dbi_test_con <- function(
  staging_volume = "",
  disposition = "EXTERNAL_LINKS",
  show_progress = TRUE,
  query_tags = list()
) {
  new(
    "DatabricksConnection",
    warehouse_id = "test_warehouse",
    host = "test_host",
    token = "test_token",
    catalog = "test_catalog",
    schema = "test_schema",
    staging_volume = staging_volume,
    disposition = disposition,
    max_active_connections = 30,
    fetch_timeout = 300,
    show_progress = show_progress,
    query_tags = query_tags
  )
}

test_that("DBI rejects invalid statements before contacting the warehouse", {
  con <- make_dbi_test_con(show_progress = FALSE)
  local_mocked_bindings(
    db_sql_exec_query = function(...) stop("unexpected SQL submission"),
    .package = "brickster"
  )
  purrr::walk(list("", "   ", NA_character_, character(), c("SELECT 1", "SELECT 2")), function(sql) {
    expect_error(dbSendQuery(con, sql), "must be provided and non-empty")
    expect_error(dbGetQuery(con, sql), "must be provided and non-empty")
    expect_error(dbSendStatement(con, sql), "must be provided and non-empty")
    expect_error(dbExecute(con, sql), "must be provided and non-empty")
  })
})

test_that("dbConnect validates tuning inputs and persists connection settings", {
  drv <- DatabricksSQL()
  state <- new.env(parent = emptyenv())
  state$opened <- FALSE

  local_mocked_bindings(
    db_sql_query = function(...) data.frame(test_connection = 1),
    dbi_connection_opened = function(conn) {
      state$opened <- TRUE
      invisible(TRUE)
    },
    .package = "brickster"
  )

  con <- dbConnect(
    drv,
    warehouse_id = "wh-1",
    host = "mock_host",
    token = "mock_token",
    disposition = "INLINE",
    max_active_connections = 12,
    fetch_timeout = 45,
    show_progress = FALSE
  )

  expect_s4_class(con, "DatabricksConnection")
  expect_identical(con@warehouse_id, "wh-1")
  expect_identical(con@disposition, "INLINE")
  expect_identical(con@max_active_connections, 12)
  expect_identical(con@fetch_timeout, 45)
  expect_false(con@show_progress)
  expect_true(state$opened)

  expect_error(
    dbConnect(
      drv,
      warehouse_id = "wh-1",
      host = "mock_host",
      token = "mock_token",
      max_active_connections = 0
    ),
    "`max_active_connections` must be a positive numeric value"
  )

  expect_error(
    dbConnect(
      drv,
      warehouse_id = "wh-1",
      host = "mock_host",
      token = "mock_token",
      fetch_timeout = 0
    ),
    "`fetch_timeout` must be a positive numeric value"
  )

  expect_error(
    dbConnect(
      drv,
      warehouse_id = "wh-1",
      host = "mock_host",
      token = "mock_token",
      show_progress = NA
    ),
    "`show_progress` must be `TRUE` or `FALSE`"
  )

  expect_error(
    dbConnect(
      drv,
      warehouse_id = "wh-1",
      host = "mock_host",
      token = "mock_token",
      disposition = "invalid"
    ),
    "'arg' should be one of"
  )
})

test_that("dbConnect validates, submits, and retains default query tags", {
  state <- new.env(parent = emptyenv())
  state$requests <- list()
  response <- make_inline_test_result()$response
  response$manifest$total_row_count <- 2L
  response$result$next_chunk_index <- NULL
  local_mocked_bindings(
    db_perform_request = function(req, ...) {
      state$requests[[length(state$requests) + 1L]] <- req
      response
    },
    dbi_connection_opened = function(...) invisible(NULL),
    .package = "brickster"
  )
  tags <- list(team = "informatics", environment = "dev")
  con <- dbConnect(DatabricksSQL(), warehouse_id = "wh-1",
    host = "mock.test", token = "mock-token", query_tags = tags)
  expect_identical(con@query_tags, tags)
  expect_identical(dbGetInfo(con)$query_tags, tags)
  expect_identical(state$requests[[1]]$body$data$query_tags, list(
    list(key = "team", value = "informatics"), list(key = "environment", value = "dev")
  ))
  expect_error(
    dbConnect(DatabricksSQL(), warehouse_id = "wh-1", query_tags = list(team = 1)),
    "query_tags"
  )
  expect_length(state$requests, 1L)

  untagged <- dbConnect(DatabricksSQL(), warehouse_id = "wh-1",
    host = "mock.test", token = "mock-token")
  expect_identical(untagged@query_tags, list())
  expect_false("query_tags" %in% names(state$requests[[2]]$body$data))
})

purrr::iwalk(
  list(dbGetQuery = dbGetQuery, dbSendQuery = dbSendQuery,
    dbExecute = dbExecute, dbSendStatement = dbSendStatement),
  function(method, method_name) {
    test_that(paste(method_name, "uses, replaces, and omits connection query tags"), {
      defaults <- list(team = "informatics", environment = "dev")
      con <- make_dbi_test_con(disposition = "INLINE", show_progress = FALSE,
        query_tags = defaults)
      state <- new.env(parent = emptyenv())
      state$requests <- list()
      response <- make_inline_test_result()$response
      response$manifest$total_row_count <- 2L
      response$result$next_chunk_index <- NULL
      local_mocked_bindings(
        db_perform_request = function(req, ...) {
          state$requests[[length(state$requests) + 1L]] <- req
          response
        },
        .package = "brickster"
      )

      method(con, "SELECT 1")
      method(con, "SELECT 1", query_tags = list(team = "override"))
      method(con, "SELECT 1", query_tags = NULL)
      method(con, "SELECT 1", query_tags = list())
      method(con, "SELECT 1")
      method(make_dbi_test_con(disposition = "INLINE", show_progress = FALSE), "SELECT 1")

      bodies <- purrr::map(state$requests, function(req) req$body$data)
      expect_identical(bodies[[1]]$query_tags, list(
        list(key = "team", value = "informatics"), list(key = "environment", value = "dev")
      ))
      expect_identical(bodies[[2]]$query_tags, list(list(key = "team", value = "override")))
      purrr::walk(bodies[c(3, 4, 6)], function(body) {
        expect_false("query_tags" %in% names(body))
      })
      expect_identical(bodies[[5]]$query_tags, bodies[[1]]$query_tags)
      expect_identical(con@query_tags, defaults)
      expect_error(method(con, "SELECT 1", query_tags = list(team = NA_character_)), "query_tags")
      expect_length(state$requests, 6L)
    })
  }
)

test_that("metadata and inline table writes inherit connection query tags", {
  tags <- list(team = "informatics")
  con <- make_dbi_test_con(show_progress = FALSE, query_tags = tags)
  state <- new.env(parent = emptyenv())
  state$requests <- list()
  response <- make_inline_test_result()$response
  response$manifest$total_row_count <- 0L
  local_mocked_bindings(
    db_perform_request = function(req, ...) {
      state$requests[[length(state$requests) + 1L]] <- req
      response
    },
    dbExistsTable = function(...) FALSE,
    .package = "brickster"
  )

  expect_identical(dbListFields(con, "target"), c("id", "label"))
  expect_true(dbWriteTable(con, "target", data.frame(id = 1L)))
  expect_length(state$requests, 3L)
  purrr::walk(state$requests, function(req) {
    expect_identical(req$body$data$query_tags, list(list(key = "team", value = "informatics")))
  })
})

test_that("volume table writes inherit connection query tags", {
  skip_if_not_installed("arrow")
  con <- make_dbi_test_con(show_progress = FALSE, query_tags = list(team = "informatics"))
  state <- new.env(parent = emptyenv())
  state$requests <- list()
  local_mocked_bindings(
    write_dataset = function(...) invisible(NULL),
    .package = "arrow"
  )
  local_mocked_bindings(
    db_volume_dir_exists = function(...) TRUE,
    db_volume_upload_dir = function(...) TRUE,
    db_volume_dir_delete = function(...) TRUE,
    db_perform_request = function(req, ...) {
      state$requests[[length(state$requests) + 1L]] <- req
      list(status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )

  db_write_table_volume(con, "`target`", data.frame(id = 1L),
    staging_volume = "/Volumes/c/s/v", show_progress = FALSE)
  expect_length(state$requests, 1L)
  expect_match(state$requests[[1]]$body$data$statement, "READ_FILES", fixed = TRUE)
  expect_identical(state$requests[[1]]$body$data$query_tags,
    list(list(key = "team", value = "informatics")))
})

test_that("dbConnect preserves validation query error details", {
  drv <- DatabricksSQL()

  local_mocked_bindings(
    db_sql_query = function(...) {
      cli::cli_abort(c(
        "HTTP 403 Forbidden.",
        "i" = "PERMISSION_DENIED: You do not have permission to use the SQL Warehouse."
      ))
    },
    .package = "brickster"
  )

  expect_error(
    dbConnect(
      drv,
      warehouse_id = "wh-1",
      host = "mock_host",
      token = "mock_token"
    ),
    regexp = paste(
      "Failed to connect to warehouse",
      "HTTP 403 Forbidden",
      "PERMISSION_DENIED",
      sep = ".*"
    )
  )
})

test_that("dbConnect keeps dynamic CLI authentication refreshable", {
  drv <- DatabricksSQL()
  state <- new.env(parent = emptyenv())
  state$validation_token <- "not-called"

  local_mocked_bindings(
    db_sql_query = function(..., token) {
      state$validation_token <- token
      data.frame(test_connection = 1)
    },
    dbi_connection_opened = function(conn) invisible(TRUE),
    .package = "brickster"
  )

  con <- dbConnect(
    drv,
    warehouse_id = "wh-1",
    host = "workspace.example.com",
    token = NULL
  )

  expect_null(state$validation_token)
  expect_null(con@token)
})

test_that("writes avoid redundant table lookups and preserve identifier components", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$lookups <- 0L
  state$sql <- character()
  local_mocked_bindings(
    dbExistsTable = function(...) {
      state$lookups <- state$lookups + 1L
      TRUE
    },
    db_sql_exec_and_wait = function(statement, ...) {
      state$sql <- c(state$sql, statement)
      list(status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )

  data <- data.frame("a.b.c" = 1L, "tick`name" = "a", check.names = FALSE)
  id <- DBI::Id(schema = "s", table = "t`1")
  expect_invisible(dbWriteTable(con, id, data, overwrite = TRUE))
  expect_identical(state$lookups, 0L)
  expect_identical(state$sql, paste0(
    "CREATE OR REPLACE TABLE `s`.`t``1` AS SELECT CAST(col1 AS INT) AS `a.b.c`, ",
    "CAST(col2 AS STRING) AS `tick``name` FROM VALUES (1, 'a')"
  ))
  expect_invisible(dbAppendTable(con, id, data))
  expect_identical(state$lookups, 1L)
  expect_identical(state$sql[[2]], "INSERT INTO `s`.`t``1` (`a.b.c`, `tick``name`) VALUES (1, 'a')")

  expect_invisible(dbAppendTable(con, "c.s.t", data))
  expect_identical(state$lookups, 2L)
  expect_identical(state$sql[[3]], "INSERT INTO `c`.`s`.`t` (`a.b.c`, `tick``name`) VALUES (1, 'a')")
})

test_that("dbCreateTable handles qualified names consistently and rejects temporary tables", {
  con <- make_dbi_test_con()
  state <- new.env(parent = emptyenv())
  state$sql <- character()
  local_mocked_bindings(
    dbExecute = function(conn, statement, ...) {
      state$sql <- c(state$sql, statement)
      0L
    },
    .package = "brickster"
  )

  tables <- list("sales.new-order", I("sales.new-order"), DBI::Id(schema = "sales", table = "new-order"))
  purrr::walk(tables, function(name) {
    expect_error(dbCreateTable(con, name, c(id = "INT"), temporary = TRUE), "separate SQL sessions")
    expect_invisible(dbCreateTable(con, name, c(id = "INT")))
  })
  expect_identical(state$sql, rep("CREATE TABLE `sales`.`new-order` (`id` INT)", 3L))
})

test_that("dbCreateTable preserves non-syntactic field names and their declared types", {
  con <- make_dbi_test_con()
  local_mocked_bindings(
    dbExecute = function(conn, statement, ...) {
      expect_identical(statement, "CREATE TABLE `s`.`t` (`order id` BIGINT, `x.y.z` DATE)")
      0L
    },
    .package = "brickster"
  )
  expect_invisible(dbCreateTable(
    con, DBI::Id(schema = "s", table = "t"), c("order id" = "BIGINT", "x.y.z" = "DATE")
  ))
})

test_that("dbAppendTable rejects missing tables without submitting an insert", {
  con <- make_dbi_test_con()
  local_mocked_bindings(
    dbExistsTable = function(...) FALSE,
    db_sql_exec_and_wait = function(...) stop("unexpected insert"),
    .package = "brickster"
  )
  purrr::walk(list("tbl", DBI::Id(table = "tbl")), function(name) {
    expect_error(dbAppendTable(con, name, data.frame(x = 1L)), "does not exist")
  })
})

test_that("volume writes require Arrow before staging for all name methods", {
  con <- make_dbi_test_con(staging_volume = "/Volumes/c/s/v")
  installed <- rlang::is_installed
  local_mocked_bindings(
    is_installed = function(pkg, ...) !identical(pkg, "arrow") && installed(pkg, ...),
    .package = "rlang"
  )
  local_mocked_bindings(
    dbExistsTable = function(...) FALSE,
    db_volume_dir_exists = function(...) stop("unexpected volume request"),
    .package = "brickster"
  )
  purrr::walk(list("tbl", I("tbl"), DBI::Id(table = "tbl")), function(name) {
    expect_error(dbWriteTable(con, name, data.frame(x = 1L)), "Volume-based writes require")
  })
})

test_that("dbWriteTable validates user input", {
  con <- make_dbi_test_con(staging_volume = "/Volumes/c/s/v")
  value <- data.frame(x = 1:3)

  expect_error(
    dbWriteTable(con, "tbl", value, overwrite = TRUE, append = TRUE),
    "Cannot specify both `overwrite = TRUE` and `append = TRUE`"
  )
  expect_error(
    dbWriteTable(con, "tbl", value, temporary = TRUE),
    "temporary = FALSE"
  )
  expect_error(
    dbWriteTable(con, "tbl", value[0, , drop = FALSE]),
    "Cannot write empty data frame"
  )
})

test_that("copy_to explains session scope before submitting a temporary write", {
  local_mocked_bindings(
    db_sql_exec_query = function(...) stop("unexpected SQL submission"),
    .package = "brickster"
  )

  err <- expect_error(
    dplyr::copy_to(make_dbi_test_con(), data.frame(id = 1L), "orders"),
    "separate SQL sessions"
  )
  expect_match(conditionMessage(err), "temporary = FALSE")
  expect_match(conditionMessage(err), "dbGetQuery")
})

test_that("invalid field types fail before looking up or writing a table", {
  con <- make_dbi_test_con()
  local_mocked_bindings(
    dbExistsTable = function(...) stop("unexpected lookup"),
    .package = "brickster"
  )
  purrr::walk(list("INT", c(x = " "), c(x = NA_character_), c(z = "INT"),
                   c(x = "INT", x = "BIGINT")), function(types) {
    expect_error(dbWriteTable(con, "tbl", data.frame(x = 1L), field.types = types), "field.types")
  })
})

test_that("dbWriteTable routes to volume path when staging is preferred", {
  con <- make_dbi_test_con(staging_volume = "/Volumes/c/s/v")
  value <- data.frame(x = 1:3)
  state <- new.env(parent = emptyenv())
  state$path <- NULL
  state$show_progress <- NULL

  local_mocked_bindings(
    dbExistsTable = function(...) FALSE,
    db_should_use_volume_method = function(...) TRUE,
    db_write_table_volume = function(
      conn,
      quoted_name,
      value,
      staging_volume,
      append,
      show_progress,
      ...
    ) {
      state$path <- "volume"
      state$show_progress <- show_progress
      invisible(TRUE)
    },
    db_write_table_standard = function(...) {
      state$path <- "standard"
      invisible(TRUE)
    },
    .package = "brickster"
  )

  expect_invisible(
    dbWriteTable(
      con,
      "tbl_volume",
      value,
      overwrite = TRUE,
      show_progress = FALSE
    )
  )
  expect_identical(state$path, "volume")
  expect_false(state$show_progress)
})

test_that("dbWriteTable rejects progress argument name", {
  con <- make_dbi_test_con(staging_volume = "/Volumes/c/s/v")
  value <- data.frame(x = 1:3)

  expect_error(
    dbWriteTable(
      con,
      "tbl_volume",
      value,
      overwrite = TRUE,
      progress = FALSE
    ),
    "Argument `progress` is not supported; use `show_progress`"
  )
})

test_that("dbWriteTable routes to standard path when volume staging is not preferred", {
  con <- make_dbi_test_con(
    staging_volume = "/Volumes/c/s/v",
    show_progress = FALSE
  )
  value <- data.frame(x = 1:3)
  state <- new.env(parent = emptyenv())
  state$path <- NULL
  state$show_progress <- NULL

  local_mocked_bindings(
    dbExistsTable = function(...) FALSE,
    db_should_use_volume_method = function(...) FALSE,
    db_write_table_volume = function(...) {
      state$path <- "volume"
      invisible(TRUE)
    },
    db_write_table_standard = function(...) {
      args <- list(...)
      state$path <- "standard"
      state$show_progress <- args$show_progress
      invisible(TRUE)
    },
    .package = "brickster"
  )

  expect_invisible(dbWriteTable(con, "tbl_standard", value, overwrite = TRUE))
  expect_identical(state$path, "standard")
  expect_false(state$show_progress)
})

test_that("an inline serialization error leaves an existing table untouched", {
  con <- make_dbi_test_con(show_progress = FALSE)
  local_mocked_bindings(
    db_generate_typed_values_sql = function(data, ...) stop("cannot serialize these values"),
    db_sql_exec_and_wait = function(...) stop("unexpected SQL execution"),
    .package = "brickster"
  )
  expect_error(
    dbWriteTable(con, "target", data.frame(id = 1L), overwrite = TRUE),
    "cannot serialize these values"
  )
})

test_that("inline writes keep one array or struct per input row", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  local_mocked_bindings(
    db_execute_statement = function(conn, statement, ...) state$sql <- statement,
    .package = "brickster"
  )

  value <- data.frame(id = 1:2, coords = I(matrix(101:104, nrow = 2L)))
  value$meta <- data.frame(active = c(TRUE, NA), label = c("O'Neil", "a\\b"))
  expect_true(dbWriteTable(con, "target", value, overwrite = TRUE))
  expect_identical(state$sql, paste0(
    "CREATE OR REPLACE TABLE `target` AS SELECT CAST(col1 AS INT) AS `id`, ",
    "CAST(col2 AS ARRAY<INT>) AS `coords`, ",
    "CAST(col3 AS STRUCT<`active`:BOOLEAN, `label`:STRING>) AS `meta` FROM VALUES ",
    "(1, array(101, 103), named_struct('active', TRUE, 'label', 'O\\'Neil')), ",
    "(2, array(102, 104), named_struct('active', NULL, 'label', 'a\\\\b'))"
  ))

  single <- data.frame(id = 1:2, coords = I(matrix(101:102, ncol = 1L)))
  expect_identical(db_generate_typed_values_sql(single), "(1, 101), (2, 102)")
})

test_that("inline array shapes and NULLs are stable across batches", {
  value <- data.frame(id = seq_len(4100L))
  value$items <- rep(list(NULL), nrow(value))
  value$items[[1L]] <- 42L
  value$items[[4096L]] <- integer()
  value$items[[4097L]] <- c(1L, NA_integer_, 3L)
  value$items[[4098L]] <- 4L
  expected <- rep("NULL", nrow(value))
  expected[c(1, 4096:4098)] <- c("array(42)", "array()", "array(1, NULL, 3)", "array(4)")
  expect_identical(
    db_generate_typed_values_sql(value),
    paste0("(", value$id, ", ", expected, ")", collapse = ", ")
  )
})

test_that("inline scalar lists remain strings and explicit arrays can have one element", {
  value <- data.frame(id = 1:3)
  value$items <- list(1L, NULL, NA_integer_)
  expect_identical(db_generate_typed_values_sql(value), "(1, '1'), (2, NULL), (3, NULL)")
  expect_identical(
    db_generate_typed_values_sql(value, db_sql_columns(value, c(items = "array<int>"))),
    "(1, array(1)), (2, NULL), (3, array(NULL))"
  )
})

test_that("inline scalar cells keep their original string and numeric representations", {
  value <- data.frame(id = 1:4)
  value$mixed <- list(list(3L), 4L, list(key = 5L), NULL)
  value$time <- list(as.POSIXlt("2024-01-01", tz = "UTC"), NULL, NULL, NULL)
  value$number <- as.hexmode(c(1L, 256L, 17L, NA_integer_))
  expect_identical(db_generate_typed_values_sql(value), paste0(
    "(1, '3', '2024-01-01', 1), (2, '4', NULL, 256), ",
    "(3, '5', NULL, 17), (4, NULL, NULL, NULL)"
  ))
})

test_that("inline singleton lists still support explicitly typed nested arrays", {
  value <- data.frame(id = 1:2)
  value$items <- list(list(1L), list(2L))
  expect_identical(db_generate_typed_values_sql(value), "(1, '1'), (2, '2')")
  columns <- db_sql_columns(value, c(items = "ARRAY<INT>"))
  expect_identical(db_generate_typed_values_sql(value, columns), "(1, array(1)), (2, array(2))")

  value$items <- list(list(1:2), list(3:4))
  expect_identical(db_generate_typed_values_sql(value),
                   "(1, array(array(1, 2))), (2, array(array(3, 4)))")
})

test_that("single-field records can still be written to existing string columns", {
  value <- data.frame(id = 1:2)
  value$detail <- list(list(code = "old"), NULL)
  columns <- db_sql_columns(value, c(detail = "STRING"))
  expect_identical(db_generate_typed_values_sql(value, columns), "(1, 'old'), (2, NULL)")
})

test_that("nested records align fields by name and preserve NULL records", {
  value <- data.frame(id = 1:4)
  value$meta <- list(
    list(x = 1L, tags = c("a", "b")), list(tags = "c", x = 2L),
    NULL, list(x = 3L)
  )
  expect_identical(dbDataType(make_dbi_test_con(), value), c(
    id = "INT", meta = "STRUCT<`x`:INT, `tags`:ARRAY<STRING>>"
  ))
  expect_identical(db_generate_typed_values_sql(value), paste0(
    "(1, named_struct('x', 1, 'tags', array('a', 'b'))), ",
    "(2, named_struct('x', 2, 'tags', array('c'))), (3, NULL), ",
    "(4, named_struct('x', 3, 'tags', NULL))"
  ))
})

test_that("lists of data frames and nested arrays preserve row boundaries", {
  value <- data.frame(id = 1:3)
  value$rows <- list(data.frame(x = 1:2), data.frame(x = integer()), NULL)
  value$grid <- list(list(1:2, 3:4), list(integer()), NULL)
  expect_identical(dbDataType(make_dbi_test_con(), value), c(
    id = "INT", rows = "ARRAY<STRUCT<`x`:INT>>", grid = "ARRAY<ARRAY<INT>>"
  ))
  expect_identical(db_generate_typed_values_sql(value), paste0(
    "(1, array(named_struct('x', 1), named_struct('x', 2)), array(array(1, 2), array(3, 4))), ",
    "(2, array(), array(array())), (3, NULL, NULL)"
  ))
})

test_that("appends reuse DESCRIBE and align nested fields with the destination", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$sql <- character()
  local_mocked_bindings(
    dbGetQuery = function(conn, statement, ...) {
      state$sql <- c(state$sql, statement)
      data.frame(
        col_name = c("items", "tags", "id"),
        data_type = c("array<struct<a:int,b:int>>", "array<string>", "int")
      )
    },
    db_sql_exec_and_wait = function(statement, ...) {
      state$sql <- c(state$sql, statement)
      list(status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )

  value <- data.frame(id = 1L)
  value$tags <- list("only")
  value$items <- list(data.frame(b = c(4L, 5L), a = c(2L, 3L)))
  expect_true(dbAppendTable(con, "target", value))
  expect_identical(state$sql, c(
    "DESCRIBE TABLE `target`",
    paste0("INSERT INTO `target` (`id`, `tags`, `items`) VALUES (1, array('only'), ",
           "array(named_struct('a', 2, 'b', 4), named_struct('a', 3, 'b', 5)))")
  ))
})

test_that("declared structs respect escaped names, nested types and omitted fields", {
  value <- data.frame(id = 1L)
  value$record <- list(list(z = list(b = 2L, a = 1L), "key,with`tick" = 3.5))
  types <- c(record = paste0(
    "STRUCT<`key,with``tick`:DECIMAL(12,2), missing STRING, z:STRUCT<a INT, b INT>>"
  ))
  expect_identical(db_generate_typed_values_sql(value, db_sql_columns(value, types)), paste0(
    "(1, named_struct('key,with`tick', 3.5, 'missing', NULL, ",
    "'z', named_struct('a', 1, 'b', 2)))"
  ))
  expect_error(
    db_sql_columns(value, c(record = "STRUCT<unrelated INT>")),
    "no field named"
  )
})

test_that("incompatible nested shapes fail before changing a table", {
  con <- make_dbi_test_con(show_progress = FALSE)
  local_mocked_bindings(
    db_execute_statement = function(...) stop("Unexpected replacement"),
    .package = "brickster"
  )
  value <- data.frame(id = 1:2)
  value$details <- list(list(a = 1L), 1:2)
  expect_error(dbWriteTable(con, "target", value, overwrite = TRUE), "named lists")
  value$details <- list(1:2, c("a", "b"))
  expect_error(dbWriteTable(con, "target", value, overwrite = TRUE), "compatible types")
})

test_that("dbWriteTable standard path supports binary columns", {
  con <- make_dbi_test_con(show_progress = FALSE)
  value <- data.frame(id = 1:3)
  value$payload <- I(list(as.raw(c(0, 15, 255)), raw(0), NULL))
  state <- new.env(parent = emptyenv())
  state$sql <- character(0)

  local_mocked_bindings(
    dbExistsTable = function(...) FALSE,
    db_should_use_volume_method = function(...) FALSE,
    dbExecute = function(conn, statement, ...) {
      state$sql <- c(state$sql, statement)
      0L
    },
    db_sql_exec_and_wait = function(statement, ...) {
      state$sql <- c(state$sql, statement)
      list(status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )

  expect_invisible(dbWriteTable(con, "tbl_binary", value, overwrite = TRUE))
  expect_identical(state$sql, paste0(
    "CREATE OR REPLACE TABLE `tbl_binary` AS SELECT CAST(col1 AS INT) AS `id`, ",
    "CAST(col2 AS BINARY) AS `payload` FROM VALUES (1, X'000FFF'), (2, X''), (3, NULL)"
  ))
})

test_that("inline SQL preserves row order, NULLs and strings across batch boundaries", {
  value <- data.frame(sep = seq_len(8200L), collapse = "east")
  value$collapse[4096:4098] <- c("O'Neil", NA_character_, "a\\b")
  value$collapse[8192L] <- "\u6771\u4eac"
  value$payload <- rep(list(NULL), nrow(value))
  value$payload[[8193L]] <- as.raw(c(0L, 255L))

  labels <- rep("'east'", nrow(value))
  labels[4096:4098] <- c("'O\\'Neil'", "NULL", "'a\\\\b'")
  labels[8192L] <- "'\u6771\u4eac'"
  bytes <- rep("NULL", nrow(value))
  bytes[8193L] <- "X'00FF'"
  expected <- paste0("(", value$sep, ", ", labels, ", ", bytes, ")", collapse = ", ")
  expect_identical(db_generate_typed_values_sql(value), expected)
})

test_that("inline SQL preserves typed scalar values and SQL NULL", {
  data <- data.frame(
    flag = c(TRUE, FALSE, NA),
    count = c(1L, NA_integer_, 3L),
    quantity = c(2.5, -1.5, NaN),
    day = as.Date(c("2026-01-31", NA, "2026-02-01")),
    item = factor(c("A", "B", NA)),
    text = c("", "NULL", NA_character_)
  )
  expect_identical(db_generate_typed_values_sql(data), paste0(
    "(TRUE, 1, 2.5, '2026-01-31', 'A', ''), ",
    "(FALSE, NULL, -1.5, NULL, 'B', 'NULL'), ",
    "(NULL, 3, NULL, '2026-02-01', NULL, NULL)"
  ))
  expect_identical(db_generate_typed_values_sql(data[0, ]), "")
})

test_that("binary SQL serialization scans columns once", {
  value <- data.frame(id = seq_len(20L))
  value$payload <- rep(list(as.raw(c(0, 255))), nrow(value))
  state <- new.env(parent = emptyenv())
  state$elements_scanned <- 0L
  original_is_binary <- db_is_binary_column

  local_mocked_bindings(
    db_is_binary_column = function(x) {
      state$elements_scanned <- state$elements_scanned + length(x)
      original_is_binary(x)
    },
    .package = "brickster"
  )

  sql <- db_generate_typed_values_sql(value)
  expected_rows <- purrr::map_chr(value$id, function(id) paste0("(", id, ", X'00FF')"))
  expect_identical(sql, paste(expected_rows, collapse = ", "))
  expect_lte(state$elements_scanned, ncol(value) * nrow(value))
})

test_that("inline timestamp columns use epoch microseconds across time zones", {
  instant <- as.POSIXct("2024-07-01 08:00:00.123456", tz = "UTC")
  withr::local_envvar(TZ = "America/New_York")
  withr::local_options(list(digits.secs = 0, scipen = -9))

  purrr::walk(c("UTC", "America/New_York", "Europe/Berlin", ""), function(tz) {
    x <- instant
    attr(x, "tzone") <- tz
    expect_identical(
      db_format_sql_column(x, is_binary = FALSE),
      "TIMESTAMP_MICROS(1719820800123456)"
    )
  })

  expect_identical(
    db_timestamp_literal(as.POSIXct("1900-06-15 12:00:00.5", tz = "UTC")),
    "TIMESTAMP_MICROS(-2194689599500000)"
  )
  expect_identical(
    db_generate_typed_values_sql(data.frame(ts = c(instant, NA))),
    "(TIMESTAMP_MICROS(1719820800123456)), (NULL)"
  )
})

test_that("timestamp SQL preserves microseconds and truncates submicroseconds", {
  values <- .POSIXct(c(
    1719820800.3, 1719820800.000001, 1719820800.123456,
    1735689599.9999996, 1104537600.000002,
    -0.3, -0.000001, -1.0000004, 0
  ), tz = "UTC")
  expected <- c(
    "1719820800300000", "1719820800000001", "1719820800123456",
    "1735689599999999", "1104537600000001",
    "-300000", "-1", "-1000000", "0"
  )

  expect_identical(
    purrr::map_chr(values, db_timestamp_literal),
    paste0("TIMESTAMP_MICROS(", expected, ")")
  )
})

test_that("inline timestamp SQL agrees with staged Parquet microseconds", {
  skip_if_not_installed("arrow")
  skip_if_not(arrow::codec_is_available("zstd"), "Arrow was built without zstd support")
  value <- data.frame(ts = .POSIXct(c(
    1719820800.3, 1719820800.000001, 1719820800.123456,
    1735689599.9999996, 1104537600.000002,
    -0.3, -0.000001, -1.0000004, 0, NA_real_
  ), tz = "Europe/Berlin"))
  path <- fs::file_temp("brickster-timestamps-")
  withr::defer(fs::dir_delete(path))
  arrow::write_dataset(value, path, format = "parquet", compression = "zstd")
  staged <- arrow::read_parquet(
    fs::dir_ls(path, glob = "*.parquet")[[1]],
    as_data_frame = FALSE
  )
  micros <- as.character(as.vector(staged$GetColumnByName("ts")$cast(arrow::int64())))
  expected_rows <- ifelse(
    is.na(micros), "(NULL)", paste0("(TIMESTAMP_MICROS(", micros, "))")
  )

  expect_identical(
    db_generate_typed_values_sql(value),
    paste(expected_rows, collapse = ", ")
  )
})

test_that("dbAppendTable standard path supports binary columns", {
  con <- make_dbi_test_con(show_progress = FALSE)
  value <- data.frame(id = 4L)
  value$payload <- I(list(as.raw(171)))
  state <- new.env(parent = emptyenv())
  state$sql <- NULL

  local_mocked_bindings(
    dbGetQuery = function(...) {
      data.frame(col_name = c("id", "payload"), data_type = c("int", "binary"))
    },
    db_should_use_volume_method = function(...) FALSE,
    db_sql_exec_and_wait = function(statement, ...) {
      state$sql <- statement
      list(status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )

  expect_invisible(dbAppendTable(con, "tbl_binary", value))
  expect_identical(
    state$sql,
    "INSERT INTO `tbl_binary` (`id`, `payload`) VALUES (4, X'AB')"
  )
})

test_that("dbWriteTable handles row.names consistently for character and Id signatures", {
  con <- make_dbi_test_con()
  state <- new.env(parent = emptyenv())
  state$char_names <- NULL
  state$id_names <- NULL

  expect_error(
    dbWriteTable(
      con,
      "tbl",
      data.frame(.row_names = c("a", "b"), x = 1:2),
      row.names = TRUE,
      overwrite = TRUE
    ),
    "column \".row_names\" already exists"
  )

  local_mocked_bindings(
    dbExistsTable = function(...) FALSE,
    db_should_use_volume_method = function(...) FALSE,
    db_write_table_standard = function(conn, quoted_name, value, ...) {
      if (any(names(value) == ".row_names")) {
        state$char_names <- names(value)
      }
      if (any(names(value) == "row_names")) {
        state$id_names <- names(value)
      }
      invisible(TRUE)
    },
    .package = "brickster"
  )

  expect_invisible(
    dbWriteTable(
      con,
      "tbl_char",
      data.frame(x = 1:2),
      row.names = TRUE,
      overwrite = TRUE
    )
  )
  expect_identical(state$char_names, c(".row_names", "x"))

  expect_invisible(
    dbWriteTable(
      con,
      DBI::Id(catalog = "c", schema = "s", table = "t"),
      data.frame(x = 1:2),
      row.names = TRUE,
      overwrite = TRUE
    )
  )
  expect_identical(state$id_names, c("row_names", "x"))
})

test_that("dbListTables quotes catalog and schema as distinct identifiers", {
  con <- make_dbi_test_con()
  local_mocked_bindings(
    dbGetQuery = function(conn, statement, ...) {
      switch(statement,
        "SHOW TABLES IN `test-catalog`.`sales``schema`" = data.frame(tableName = "t_a"),
        "SHOW TABLES IN `sales``schema`" = data.frame(table_name = "t_b"),
        "SHOW TABLES" = data.frame(any_name = c("x", "y")),
        stop("Unexpected statement: ", statement)
      )
    },
    .package = "brickster"
  )

  con@catalog <- "test-catalog"
  con@schema <- "sales`schema"
  expect_identical(dbListTables(con), "t_a")
  con@catalog <- ""
  expect_identical(dbListTables(con), "t_b")
  con@schema <- ""
  expect_identical(dbListTables(con), c("x", "y"))
})

test_that("dbListFields uses a zero-row query", {
  local_mocked_bindings(
    db_sql_query = function(statement, ...) {
      expect_identical(statement, "SELECT * FROM `t` LIMIT 0")
      tibble::tibble(id = integer())
    },
    db_sql_exec_query = function(...) stop("Unexpected asynchronous query"),
    .package = "brickster"
  )

  con <- make_dbi_test_con()
  purrr::walk(list("t", I("t"), DBI::Id(table = "t")), function(name) {
    expect_identical(dbListFields(con, name), "id")
  })
})

test_that("dbReadTable forwards preview limits for each table name type", {
  con <- make_dbi_test_con()
  local_mocked_bindings(
    db_sql_query = function(statement, row_limit, ...) {
      expect_identical(statement, "SELECT * FROM `sales`.`orders`")
      expect_equal(row_limit, 2)
      data.frame(id = seq_len(row_limit))
    },
    .package = "brickster"
  )

  tables <- list("sales.orders", I("sales.orders"), DBI::Id(schema = "sales", table = "orders"))
  purrr::walk(tables, function(table) {
    expect_identical(dbReadTable(con, name = table, n = 2)$id, 1:2)
  })
})

test_that("dbRemoveTable and dbReadTable support character, Id, and AsIs inputs", {
  con <- make_dbi_test_con()
  state <- new.env(parent = emptyenv())
  state$drop_sql <- character(0)
  state$read_sql <- character(0)

  local_mocked_bindings(
    dbExecute = function(conn, statement, ...) {
      state$drop_sql <- c(state$drop_sql, statement)
      0L
    },
    dbGetQuery = function(conn, statement, ...) {
      state$read_sql <- c(state$read_sql, statement)
      data.frame(x = length(state$read_sql))
    },
    .package = "brickster"
  )

  dbRemoveTable(con, '"tbl_char"')
  dbRemoveTable(con, DBI::Id(catalog = "c", schema = "s", table = "t"))
  dbRemoveTable(con, I("asis_tbl"))

  expect_identical(state$drop_sql[[1]], "DROP TABLE `tbl_char`")
  expect_match(state$drop_sql[[2]], "DROP TABLE `c`\\.`s`\\.`t`")
  expect_identical(state$drop_sql[[3]], "DROP TABLE `asis_tbl`")

  out_char <- dbReadTable(con, '"tbl_char"')
  out_id <- dbReadTable(con, DBI::Id(catalog = "c", schema = "s", table = "t"))
  out_asis <- dbReadTable(con, I("asis_tbl"))

  expect_identical(out_char$x, 1L)
  expect_identical(out_id$x, 2L)
  expect_identical(out_asis$x, 3L)
  expect_identical(state$read_sql[[1]], "SELECT * FROM `tbl_char`")
  expect_match(state$read_sql[[2]], "SELECT \\* FROM `c`\\.`s`\\.`t`")
  expect_identical(state$read_sql[[3]], "SELECT * FROM `asis_tbl`")
})

test_that("query execution DBI methods dispatch expected options", {
  con <- make_dbi_test_con(staging_volume = "/Volumes/c/s/v")
  state <- new.env(parent = emptyenv())
  state$query_calls <- list()
  state$exec_calls <- list()
  state$next_id <- 0L

  local_mocked_bindings(
    db_sql_exec_query = function(...) {
      args <- list(...)
      state$next_id <- state$next_id + 1L
      state$query_calls[[length(state$query_calls) + 1L]] <- args
      list(statement_id = paste0("stmt-", state$next_id))
    },
    db_sql_query = function(...) {
      args <- list(...)
      state$query_calls[[length(state$query_calls) + 1L]] <- args
      data.frame(ok = TRUE)
    },
    db_sql_exec_and_wait = function(...) {
      args <- list(...)
      state$exec_calls[[length(state$exec_calls) + 1L]] <- args
      if (startsWith(args$statement, "SET ")) return(list(statement_id = "stmt-2"))
      if (grepl("^DROP TABLE", args$statement)) {
        return(list(manifest = list()))
      }
      list(manifest = list(total_row_count = 5))
    },
    .package = "brickster"
  )

  res_query <- dbSendQuery(con, "SELECT 1")
  expect_s4_class(res_query, "DatabricksResult")
  expect_identical(res_query@statement_id, "stmt-1")

  res_stmt <- dbSendStatement(con, "SET spark.sql.shuffle.partitions = 1")
  expect_s4_class(res_stmt, "DatabricksResult")
  expect_identical(res_stmt@statement_id, "stmt-2")
  expect_true(dbHasCompleted(res_stmt))

  out_limit <- dbGetQuery(con, "SELECT * FROM some_table LIMIT 0")
  expect_identical(out_limit$ok, TRUE)

  out_regular <- dbGetQuery(con, "SELECT * FROM some_table", disposition = "EXTERNAL_LINKS")
  expect_identical(out_regular$ok, TRUE)

  rows_known <- dbExecute(con, "SELECT * FROM some_table")
  expect_identical(rows_known, 5L)

  rows_unknown <- dbExecute(con, "DROP TABLE IF EXISTS t")
  expect_identical(rows_unknown, 0L)

  expect_identical(state$query_calls[[1]]$wait_timeout, "0s")
  expect_identical(state$query_calls[[1]]$disposition, "EXTERNAL_LINKS")
  expect_identical(state$query_calls[[1]]$format, "ARROW_STREAM")
  expect_identical(state$exec_calls[[1]]$disposition, "EXTERNAL_LINKS")
  expect_identical(state$exec_calls[[1]]$wait_timeout, "10s")
  expect_identical(state$query_calls[[2]]$disposition, "EXTERNAL_LINKS")
  expect_true(state$query_calls[[2]]$show_progress)
  expect_identical(state$query_calls[[3]]$disposition, "EXTERNAL_LINKS")

  con_inline <- make_dbi_test_con(disposition = "INLINE")
  res_inline <- dbSendQuery(con_inline, "SELECT 2")
  expect_s4_class(res_inline, "DatabricksResult")
  expect_identical(state$query_calls[[4]]$disposition, "INLINE")
  expect_identical(state$query_calls[[4]]$format, "JSON_ARRAY")

  out_inline <- dbGetQuery(con_inline, "SELECT * FROM inline_table")
  expect_identical(out_inline$ok, TRUE)
  expect_identical(state$query_calls[[5]]$disposition, "INLINE")
})

test_that("dbSendStatement returns a completed result after a pending write", {
  con <- make_dbi_test_con(show_progress = FALSE)
  local_mocked_bindings(
    db_sql_exec_query = function(...) {
      list(statement_id = "dml", status = list(state = "PENDING"))
    },
    db_sql_exec_status = function(statement_id, ...) {
      expect_identical(statement_id, "dml")
      list(statement_id = statement_id, status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )
  res <- dbSendStatement(con, "INSERT INTO t SELECT id FROM range(4)")
  expect_true(dbHasCompleted(res))
  expect_equal(dbGetRowsAffected(res), -1)
  expect_equal(dbGetRowCount(res), 0)
  expect_equal(nrow(dbFetch(res)), 0L)
  expect_invisible(dbClearResult(res))
  expect_false(dbIsValid(res))
})

test_that("dbSendStatement propagates errors that arrive after submission", {
  con <- make_dbi_test_con(show_progress = FALSE)
  local_mocked_bindings(
    db_sql_exec_query = function(...) {
      list(statement_id = "dml", status = list(state = "RUNNING"))
    },
    db_sql_exec_status = function(...) {
      list(status = list(state = "FAILED", error = list(message = "Invalid input")))
    },
    .package = "brickster"
  )
  expect_error(dbSendStatement(con, "INSERT INTO t VALUES (1)"),
               "Invalid input", class = "brickster_sql_error")
})

test_that("query and fetch progress default to connection setting", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$query_progress <- NULL
  state$fetch_progress <- NULL

  local_mocked_bindings(
    db_sql_query = function(show_progress, ...) {
      state$query_progress <- c(state$query_progress, show_progress)
      data.frame(ok = TRUE)
    },
    db_sql_exec_status = function(...) {
      list(
        statement_id = "stmt-external",
        status = list(state = "SUCCEEDED"),
        manifest = list(
          format = "ARROW_STREAM",
          total_chunk_count = 1L,
          total_row_count = 1L,
          schema = list(columns = list(
            list(name = "ok", type_name = "BOOLEAN")
          ))
        ),
        result = list(external_links = list(
          list(external_link = "https://example.test/result")
        ))
      )
    },
    db_sql_fetch_results = function(show_progress, ...) {
      state$fetch_progress <- show_progress
      data.frame(ok = TRUE)
    },
    .package = "brickster"
  )

  expect_identical(dbGetQuery(con, "SELECT 1")$ok, TRUE)
  expect_identical(
    dbGetQuery(con, "SELECT 1", show_progress = TRUE)$ok,
    TRUE
  )

  res <- new(
    "DatabricksResult",
    statement_id = "stmt-external",
    statement = "SELECT 1",
    connection = con,
    completed = FALSE,
    rows_fetched = 0
  )
  expect_identical(dbFetch(res)$ok, TRUE)

  expect_identical(state$query_progress, c(FALSE, TRUE))
  expect_false(state$fetch_progress)
})

test_that("dbFetch reports terminal errors before attempting to fetch results", {
  con <- make_dbi_test_con(show_progress = FALSE)
  local_mocked_bindings(
    db_sql_exec_query = function(...) list(statement_id = "stmt-1"),
    db_sql_exec_status = function(...) {
      list(status = list(state = "FAILED", error = list(message = "Invalid column {x}")))
    },
    db_sql_fetch_results = function(...) stop("unexpected fetch"),
    .package = "brickster"
  )

  res <- dbSendQuery(con, "SELECT x FROM tbl")
  expect_error(dbFetch(res), "Invalid column {x}", fixed = TRUE)
})

test_that("dbFetch processes inline results from dbSendQuery", {
  con <- make_dbi_test_con(disposition = "INLINE")
  res <- new(
    "DatabricksResult",
    statement_id = "stmt-inline",
    statement = "SELECT 1 UNION ALL SELECT 2",
    connection = con,
    completed = FALSE,
    rows_fetched = 0
  )

  local_mocked_bindings(
    db_sql_exec_status = function(...) {
      list(
        statement_id = "stmt-inline",
        status = list(state = "SUCCEEDED"),
        manifest = list(
          format = "JSON_ARRAY",
          total_chunk_count = 1L,
          total_row_count = 2L,
          schema = list(columns = list(
            list(name = "id", type_name = "INT")
          ))
        ),
        result = list(data_array = list(list("1"), list("2")))
      )
    },
    db_sql_fetch_external = function(...) {
      stop("external result fetcher should not be called")
    },
    .package = "brickster"
  )

  out <- dbFetch(res)

  expect_s3_class(out, "tbl_df")
  expect_identical(out$id, c("1", "2"))
})

purrr::walk(c("JSON_ARRAY", "ARROW_STREAM"), function(format) {
  test_that(paste("dbFetch preserves empty result schema for", format), {
    fixture <- make_inline_test_result()
    fixture$response$manifest$format <- format
    fixture$response$manifest$total_row_count <- 0L
    fixture$response$manifest$total_chunk_count <- 0L
    fixture$response$manifest$chunks <- list()
    fixture$response$result <- list()
    res <- new(
      "DatabricksResult",
      statement_id = "stmt-empty",
      statement = "SELECT id, label FROM example WHERE FALSE",
      connection = make_dbi_test_con(show_progress = FALSE),
      completed = FALSE,
      rows_fetched = 0
    )

    local_mocked_bindings(
      db_sql_exec_status = function(...) fixture$response,
      db_perform_request = function(...) stop("unexpected result request"),
      .package = "brickster"
    )

    id <- if (format == "JSON_ARRAY") character() else integer()
    expect_identical(dbFetch(res), tibble::tibble(id = id, label = character()))
  })
})

purrr::walk(c("get", "fetch", "fetch-limited"), function(method) {
  test_that(paste("DBI INLINE retrieves multiple chunks with", method), {
    fixture <- make_inline_test_result()
    con <- make_dbi_test_con(show_progress = FALSE)
    con@host <- "dbi-inline.test"
    con@fetch_timeout <- 23
    state <- new.env(parent = emptyenv())
    state$chunks <- integer()

    local_mocked_bindings(
      db_sql_exec_query = function(disposition, format, ...) {
        expect_identical(disposition, "INLINE")
        expect_identical(format, "JSON_ARRAY")
        list(statement_id = "stmt-inline", status = list(state = "RUNNING"))
      },
      db_sql_exec_status = function(...) fixture$response,
      db_perform_request = function(req, ...) {
        index <- as.integer(sub(".*/chunks/", "", req$url))
        state$chunks <- c(state$chunks, index)
        expect_identical(
          req$url,
          paste0("https://dbi-inline.test/api/2.0/sql/statements/stmt-inline/result/chunks/", index)
        )
        expect_identical(httr2::req_get_headers(req, "reveal")$Authorization, "Bearer test_token")
        expect_equal(req$options$timeout_ms, 23000)
        fixture$chunks[[index + 1L]]
      },
      .package = "brickster"
    )

    if (method == "get") {
      out <- dbGetQuery(con, "SELECT id, label FROM example", disposition = "INLINE")
    } else {
      res <- dbSendQuery(con, "SELECT id, label FROM example", disposition = "INLINE")
      out <- dbFetch(res, n = if (method == "fetch-limited") 3 else -1)
    }

    expected_rows <- if (method == "fetch-limited") 3L else 6L
    expect_s3_class(out, "tbl_df")
    expect_identical(out$id, as.character(seq_len(expected_rows) - 1L))
    expect_identical(
      out$label,
      c(NA, NA, "two", "three", NA, "five")[seq_len(expected_rows)]
    )
    expect_identical(state$chunks, if (method == "fetch-limited") 1L else c(1L, 2L))
  })
})

test_that("dbGetQuery forwards n and honors the stricter of two row limits", {
  con <- make_dbi_test_con(disposition = "INLINE", show_progress = FALSE)
  response <- make_inline_test_result()$response
  state <- new.env(parent = emptyenv())
  state$limits <- numeric()
  local_mocked_bindings(
    db_perform_request = function(req, ...) {
      expect_identical(req$method, "POST")
      state$limits <- c(state$limits, req$body$data$row_limit)
      response
    },
    .package = "brickster"
  )

  expect_identical(dbGetQuery(con, "SELECT * FROM t", n = 0), tibble::tibble(id = character(), label = character()))
  expect_identical(dbGetQuery(con, "SELECT * FROM t", n = 2)$id, c("0", "1"))
  expect_identical(dbGetQuery(con, "SELECT * FROM t", n = 2, row_limit = 1)$id, "0")
  expect_error(dbGetQuery(con, "SELECT * FROM t", n = -2), "whole number")
  expect_error(dbGetQuery(con, "SELECT * FROM t", n = NA), "whole number")
  expect_error(dbGetQuery(con, "SELECT * FROM t", n = 1, row_limit = c(1, 2)), "row_limit")
  expect_error(dbGetQuery(con, NA_character_), "statement")
  expect_equal(state$limits, c(1, 2, 1))
})

test_that("dbColumnInfo waits once for metadata without consuming rows", {
  con <- make_dbi_test_con(disposition = "INLINE", show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$polls <- 0L
  local_mocked_bindings(Sys.sleep = function(...) NULL, .package = "base")
  local_mocked_bindings(
    db_sql_exec_query = function(...) list(statement_id = "stmt-inline"),
    db_sql_exec_status = function(...) {
      state$polls <- state$polls + 1L
      if (state$polls == 1L) return(list(status = list(state = "RUNNING")))
      make_inline_test_result()$response
    },
    .package = "brickster"
  )
  res <- dbSendQuery(con, "SELECT id, label FROM t")
  info <- dbColumnInfo(res)
  expect_identical(info$name, c("id", "label"))
  expect_identical(info$type, c("LONG", "STRING"))
  expect_identical(dbColumnInfo(res), info)
  expect_equal(dbGetRowCount(res), 0)
  expect_identical(dbFetch(res, 1)$id, "0")
  expect_identical(state$polls, 2L)
})

test_that("INLINE pages bind across SQL nulls without losing numeric precision", {
  fixture <- make_inline_test_result()
  fixture$response$result$data_array[[1L]][[1L]] <- "9223372036854775807"
  fixture$response$result$data_array[[2L]][[1L]] <- "-2147483648"
  con <- make_dbi_test_con(disposition = "INLINE", show_progress = FALSE)
  local_mocked_bindings(
    db_sql_exec_query = function(...) list(statement_id = "stmt-inline"),
    db_sql_exec_status = function(...) fixture$response,
    db_perform_request = function(req, ...) {
      index <- as.integer(sub(".*/chunks/", "", req$url))
      fixture$chunks[[index + 1L]]
    },
    .package = "brickster"
  )

  res <- dbSendQuery(con, "SELECT * FROM t")
  pages <- purrr::map(c(0, 2, 2, 2, 2), function(n) dbFetch(res, n))
  expect_identical(pages[[1L]], pages[[5L]])
  expect_identical(pages[[2L]]$label, rep(NA_character_, 2))
  rows <- purrr::list_rbind(pages)
  expect_identical(rows$id, c("9223372036854775807", "-2147483648", "2", "3", "4", "5"))
  expect_identical(rows$label, c(NA, NA, "two", "three", NA, "five"))
  expect_equal(dbGetRowCount(res), 6)
  expect_true(dbHasCompleted(res))
})

test_that("partial INLINE fetches advance independently and reuse unread rows", {
  fixture <- make_inline_test_result()
  con <- make_dbi_test_con(disposition = "INLINE", show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$chunks <- integer()
  state$polls <- 0L
  local_mocked_bindings(
    db_sql_exec_query = function(...) list(statement_id = "stmt-inline"),
    db_sql_exec_status = function(...) {
      state$polls <- state$polls + 1L
      fixture$response
    },
    db_perform_request = function(req, ...) {
      index <- as.integer(sub(".*/chunks/", "", req$url))
      state$chunks <- c(state$chunks, index)
      fixture$chunks[[index + 1L]]
    },
    .package = "brickster"
  )

  res <- dbSendQuery(con, "SELECT * FROM t")
  other <- dbSendQuery(con, "SELECT * FROM t")
  expect_false(dbHasCompleted(res))
  expect_identical(dbFetch(res, 0), tibble::tibble(id = character(), label = character()))
  expect_equal(dbGetRowCount(res), 0)
  expect_identical(dbFetch(res, 3)$id, c("0", "1", "2"))
  expect_false(dbHasCompleted(res))
  expect_equal(dbGetRowCount(res), 3)
  expect_identical(dbFetch(other, 1)$id, "0")
  expect_identical(dbFetch(res, 1)$id, "3")
  expect_identical(state$chunks, 1L)
  last <- dbFetch(res)
  expect_identical(last$id, c("4", "5"))
  expect_true(dbHasCompleted(res))
  expect_equal(dbGetRowCount(res), 6)
  expect_identical(dbFetch(res), last[0, ])
  expect_identical(dbColumnInfo(res)$name, c("id", "label"))
  expect_identical(state$chunks, 1:2)
  expect_false(dbHasCompleted(other))
  expect_true(dbIsValid(other))
  expect_invisible(dbClearResult(other))
  expect_false(dbIsValid(other))
  purrr::walk(list(dbFetch, dbColumnInfo, dbGetRowCount, dbGetStatement,
                   dbGetRowsAffected, dbHasCompleted), function(method) {
    expect_error(method(other), "cleared")
  })
  expect_output(show(other), "cleared")
  expect_warning(dbClearResult(other), "already been cleared")
  expect_identical(state$polls, 2L)
})

purrr::walk(c("complete", "absent", "partial"), function(metadata) {
  test_that(paste("external fetches reuse chunks with", metadata, "offsets"), {
    response <- make_external_test_result()
    if (metadata == "absent") {
      response$manifest$chunks <- NULL
    } else if (metadata == "partial") {
      response$manifest$chunks[[2]]$row_offset <- NULL
    }
    con <- make_dbi_test_con(show_progress = FALSE)
    state <- new.env(parent = emptyenv())
    state$downloads <- integer()
    perform <- function(req, ...) {
      if (startsWith(req$url, "https://files.test/")) {
        state$downloads <- c(state$downloads, as.integer(fs::path_file(req$url)))
      }
      external_chunk_response(req)
    }
    local_mocked_bindings(
      db_sql_exec_query = function(...) list(statement_id = response$statement_id),
      db_sql_exec_status = function(...) response,
      .package = "brickster"
    )
    local_mocked_bindings(
      req_perform = perform,
      req_perform_parallel = function(reqs, ...) purrr::map(reqs, perform),
      .package = "httr2"
    )
    res <- dbSendQuery(con, "SELECT id FROM t")
    expect_identical(dbFetch(res, 0), tibble::tibble(id = integer()))
    expect_length(state$downloads, 0L)
    expect_identical(dbFetch(res, 1)$id, 0L)
    expect_identical(state$downloads, 0L)
    expect_identical(dbFetch(res, 2)$id, 1:2)
    expect_identical(state$downloads, 0:1)
    expect_identical(dbFetch(res, 1)$id, 3L)
    expect_identical(state$downloads, 0:1)
    expect_identical(dbFetch(res, NA)$id, 4:5)
    expect_identical(state$downloads, 0:2)
    expect_true(dbHasCompleted(res))
    expect_equal(dbGetRowCount(res), 6)
  })
})

test_that("a failed external download keeps the last unread rows for a retry", {
  response <- make_external_test_result()
  response$manifest$chunks <- NULL
  state <- new.env(parent = emptyenv())
  state$fail <- FALSE
  local_mocked_bindings(
    db_sql_exec_query = function(...) list(statement_id = response$statement_id),
    db_sql_exec_status = function(...) response,
    db_sql_fetch_external = function(resp, indices, ...) {
      if (state$fail) stop("download interrupted")
      purrr::map(indices, ipc_response)
    },
    .package = "brickster"
  )
  res <- dbSendQuery(make_dbi_test_con(show_progress = FALSE), "SELECT id FROM t")
  expect_identical(dbFetch(res, 1)$id, 0L)
  state$fail <- TRUE
  expect_error(dbFetch(res, 2), "download interrupted")
  expect_equal(dbGetRowCount(res), 1)
  state$fail <- FALSE
  expect_identical(dbFetch(res, 4)$id, 1:4)
  expect_identical(dbFetch(res)$id, 5L)
  expect_true(dbHasCompleted(res))
})

test_that("a failed fetch can be retried without losing or repeating rows", {
  fixture <- make_inline_test_result()
  con <- make_dbi_test_con(disposition = "INLINE", show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$fail <- TRUE
  local_mocked_bindings(
    db_sql_exec_query = function(...) list(statement_id = "stmt-inline"),
    db_sql_exec_status = function(...) fixture$response,
    db_perform_request = function(req, ...) {
      if (state$fail) stop("fetch interrupted")
      index <- as.integer(sub(".*/chunks/", "", req$url))
      fixture$chunks[[index + 1L]]
    },
    .package = "brickster"
  )
  res <- dbSendQuery(con, "SELECT * FROM t")
  purrr::walk(list(-2, 1.5, "2", c(1, 2), NaN), function(n) {
    expect_error(dbFetch(res, n), "whole number")
  })
  expect_identical(dbFetch(res, 1)$id, "0")
  expect_error(dbFetch(res, 2), "fetch interrupted")
  expect_equal(dbGetRowCount(res), 1)
  state$fail <- FALSE
  expect_identical(dbFetch(res, Inf)$id, as.character(1:5))
  expect_true(dbHasCompleted(res))
})

test_that("volume-method selection warns/errors at size thresholds", {
  expect_true(db_should_use_volume_method(data.frame(x = 1), "/Volumes/c/s/v"))
  expect_true(db_should_use_volume_method(data.frame(x = seq_len(60001)), "/Volumes/c/s/v"))
  expect_false(db_should_use_volume_method(data.frame(x = 1), NULL))

  expect_warning(
    expect_false(db_should_use_volume_method(data.frame(x = seq_len(20000)), NULL)),
    "will be slow"
  )

  expect_error(
    db_should_use_volume_method(data.frame(x = seq_len(60001)), NULL),
    "Cannot write 60001 rows without volume staging"
  )
})

test_that("db_write_table_volume errors when staging directory is missing", {
  skip_if_not_installed("arrow")
  con <- make_dbi_test_con()
  state <- new.env(parent = emptyenv())
  state$requests <- character()
  perform <- httr2::req_perform

  local_mocked_bindings(
    req_perform = function(req, ...) {
      state$requests <- c(state$requests, paste(req$method, req$url))
      perform(req, ..., mock = function(req) httr2::response(status_code = 404))
    },
    .package = "httr2"
  )

  expect_error(
    db_write_table_volume(
      conn = con,
      quoted_name = DBI::SQL("`tbl`"),
      value = data.frame(x = 1L),
      staging_volume = "/Volumes/c/s/v",
      append = FALSE,
      show_progress = FALSE
    ),
    "Staging volume directory does not exist"
  )
  expect_identical(state$requests, "HEAD https://test_host/api/2.0/fs/directories/Volumes/c/s/v")
})

test_that("db_write_table_volume executes create flow when append is FALSE", {
  testthat::skip_if_not_installed("arrow")
  con <- make_dbi_test_con()
  state <- new.env(parent = emptyenv())
  state$sql <- NULL
  state$uploaded <- NULL
  state$deleted <- NULL

  local_mocked_bindings(
    is_valid_volume_path = function(path) path,
    db_volume_dir_exists = function(...) TRUE,
    db_volume_upload_dir = function(local_dir, volume_dir, ...) {
      state$uploaded <- volume_dir
      invisible(TRUE)
    },
    db_sql_exec_and_wait = function(statement, ...) {
      state$sql <- statement
      list(status = list(state = "SUCCEEDED"))
    },
    db_volume_dir_delete = function(path, recursive = FALSE, ...) {
      state$deleted <- path
      invisible(TRUE)
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    write_dataset = function(dataset, path, ...) {
      fs::dir_create(path)
      writeLines("part", fs::path(path, "part-0.parquet"))
      invisible(NULL)
    },
    .package = "arrow"
  )

  expect_no_error(
    db_write_table_volume(
      conn = con,
      quoted_name = DBI::SQL("`tbl`"),
      value = data.frame(x = c(1L, 2L)),
      staging_volume = "/Volumes/c/s/v",
      append = FALSE,
      show_progress = FALSE
    )
  )

  expect_match(state$sql, "^CREATE TABLE .* AS SELECT \\* FROM READ_FILES")
  expect_identical(state$deleted, state$uploaded)
})

test_that("db_write_table_volume staging names don't depend on the seed", {
  testthat::skip_if_not_installed("arrow")
  withr::local_preserve_seed()
  con <- make_dbi_test_con()
  state <- new.env(parent = emptyenv())
  state$uploaded <- character()

  local_mocked_bindings(
    db_volume_dir_exists = function(...) TRUE,
    db_volume_upload_dir = function(local_dir, volume_dir, ...) {
      state$uploaded <- c(state$uploaded, volume_dir)
      invisible(TRUE)
    },
    db_sql_exec_and_wait = function(...) invisible(NULL),
    db_volume_dir_delete = function(...) invisible(TRUE),
    .package = "brickster"
  )
  local_mocked_bindings(
    write_dataset = function(dataset, path, ...) fs::dir_create(path),
    .package = "arrow"
  )
  write <- function() {
    set.seed(42)
    db_write_table_volume(
      con,
      DBI::SQL("`tbl`"),
      data.frame(x = 1L),
      "/Volumes/c/s/v",
      show_progress = FALSE
    )
  }

  write()
  write()
  expect_length(unique(state$uploaded), 2)
})

test_that("db_write_table_volume executes append flow when append is TRUE", {
  testthat::skip_if_not_installed("arrow")
  con <- make_dbi_test_con()
  state <- new.env(parent = emptyenv())
  state$sql <- NULL
  state$uploaded <- NULL
  state$deleted <- NULL

  local_mocked_bindings(
    is_valid_volume_path = function(path) path,
    db_volume_dir_exists = function(...) TRUE,
    db_volume_upload_dir = function(local_dir, volume_dir, ...) {
      state$uploaded <- volume_dir
      invisible(TRUE)
    },
    db_sql_exec_and_wait = function(statement, ...) {
      state$sql <- statement
      list(status = list(state = "SUCCEEDED"))
    },
    db_volume_dir_delete = function(path, recursive = FALSE, ...) {
      state$deleted <- path
      invisible(TRUE)
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    write_dataset = function(dataset, path, ...) {
      fs::dir_create(path)
      writeLines("part", fs::path(path, "part-0.parquet"))
      invisible(NULL)
    },
    .package = "arrow"
  )

  expect_no_error(
    db_write_table_volume(
      conn = con,
      quoted_name = DBI::SQL("`tbl`"),
      value = data.frame(x = c(1L, 2L)),
      staging_volume = "/Volumes/c/s/v",
      append = TRUE,
      show_progress = FALSE
    )
  )

  expect_match(state$sql, "INSERT INTO `tbl` (`x`) SELECT * FROM READ_FILES(", fixed = TRUE)
  expect_identical(state$deleted, state$uploaded)
})

test_that("dbExistsTable recognises missing tables on submission and after polling", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$poll <- FALSE
  missing <- list(status = list(
    state = "FAILED", sql_state = "42P01",
    error = list(error_code = "BAD_REQUEST", message = "Table missing")
  ))
  local_mocked_bindings(
    db_sql_exec_query = function(...) {
      if (state$poll) list(status = list(state = "PENDING"), statement_id = "id") else missing
    },
    db_sql_exec_status = function(...) missing,
    .package = "brickster"
  )

  expect_false(dbExistsTable(con, "missing"))
  state$poll <- TRUE
  expect_false(dbExistsTable(con, DBI::Id(schema = "s", table = "missing")))
  expect_false(dbExistsTable(con, I("s.missing")))
})

test_that("failed table lookups prevent writes and preserve the warehouse error", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$queries <- character()
  state$timeout <- FALSE
  local_mocked_bindings(
    db_sql_exec_query = function(statement, ...) {
      state$queries <- c(state$queries, statement)
      if (state$timeout) stop("Request timed out")
      list(status = list(
        state = "FAILED", sql_state = "42501",
        error = list(error_code = "BAD_REQUEST", message = "Access denied for {table}")
      ))
    },
    .package = "brickster"
  )

  err <- expect_error(dbWriteTable(con, "restricted", data.frame(id = 1L)),
                      "Access denied for \\{table\\}", class = "brickster_sql_error")
  expect_identical(err$sql_state, "42501")
  state$timeout <- TRUE
  expect_error(dbWriteTable(con, DBI::Id(table = "restricted"), data.frame(id = 1L)),
               "Request timed out")
  expect_identical(state$queries, rep("DESCRIBE TABLE `restricted`", 2))
})

test_that("table methods use the same quoted name and preserve literal column names", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$sql <- character()
  local_mocked_bindings(
    db_sql_query = function(statement, ...) {
      state$sql <- c(state$sql, statement)
      data.frame(x = 1L)
    },
    db_sql_exec_and_wait = function(statement, ...) {
      state$sql <- c(state$sql, statement)
      list(manifest = list(total_row_count = 0L))
    },
    .package = "brickster"
  )

  table <- "my schema.order`s"
  name <- "`my schema`.`order``s`"
  field <- "`a.b``c`"
  input <- data.frame(x = 1L)
  names(input) <- "a.b`c"
  expect_true(dbExistsTable(con, table))
  expect_identical(dbListFields(con, table), "x")
  expect_equal(dbReadTable(con, table)$x, 1L)
  expect_true(dbCreateTable(con, table, input))
  expect_true(dbWriteTable(con, table, input, append = TRUE))
  expect_true(dbRemoveTable(con, table))
  expect_identical(state$sql, c(
    paste("DESCRIBE TABLE", name),
    paste("SELECT * FROM", name, "LIMIT 0"),
    paste("SELECT * FROM", name),
    paste0("CREATE TABLE ", name, " (", field, " INT)"),
    paste("DESCRIBE TABLE", name),
    paste0("INSERT INTO ", name, " (", field, ") VALUES (1)"),
    paste("DROP TABLE", name)
  ))
  expect_true(dbExistsTable(con, DBI::SQL(name)))
  expect_true(dbExistsTable(con, DBI::Id(schema = "my schema", table = "order`s")))
  expect_true(dbExistsTable(con, name))
  expect_identical(tail(state$sql, 3), rep(paste("DESCRIBE TABLE", name), 3))
  expect_error(dbRemoveTable(con, c("a", "b")), "single")
  expect_error(dbExistsTable(con, NA_character_), "single")
})

purrr::walk(c("CREATE TABLE", "INSERT INTO", "CREATE OR REPLACE"), function(failure) {
  test_that(paste("typed overwrites clean up after a failed", failure), {
    con <- make_dbi_test_con(show_progress = FALSE)
    state <- new.env(parent = emptyenv())
    state$sql <- character()
    local_mocked_bindings(
      db_sql_exec_and_wait = function(statement, ...) {
        state$sql <- c(state$sql, statement)
        if (startsWith(statement, failure)) stop("Warehouse rejected the statement")
        list(status = list(state = "SUCCEEDED"))
      },
      .package = "brickster"
    )
    key <- DBI::Id(catalog = "cat", schema = "my.schema", table = "t.x")
    expect_error(
      dbWriteTable(con, key, data.frame(code = "abc"), overwrite = TRUE,
                   field.types = c(code = "VARCHAR(3)")),
      "Warehouse rejected"
    )
    stage <- sub("CREATE TABLE (.*) \\(.*", "\\1", state$sql[[1]])
    expect_true(startsWith(stage, "`cat`.`my.schema`.`brickster_stage_"))
    if (failure == "CREATE TABLE") {
      expect_length(state$sql, 1L)
    } else {
      expect_identical(state$sql[[2]], paste("INSERT INTO", stage, "(`code`) VALUES ('abc')"))
      expect_identical(tail(state$sql, 1), paste("DROP TABLE IF EXISTS", stage))
      if (failure == "INSERT INTO") {
        expect_length(state$sql, 3L)
        expect_false(any(grepl("`t.x`", state$sql, fixed = TRUE)))
      } else {
        expect_identical(state$sql[[3]], paste("CREATE OR REPLACE TABLE `cat`.`my.schema`.`t.x` DEEP CLONE", stage))
      }
    }
  })
})

test_that("a staging cleanup failure preserves the original insert failure", {
  local_mocked_bindings(
    db_sql_exec_and_wait = function(statement, ...) {
      if (startsWith(statement, "INSERT")) stop("Rejected rows")
      if (startsWith(statement, "DROP")) stop("Cleanup failed")
      list(status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )
  expect_warning(
    expect_error(
      dbWriteTable(make_dbi_test_con(show_progress = FALSE), "target", data.frame(id = 1L),
                   field.types = c(id = "INT"), overwrite = TRUE),
      "Rejected rows"
    ),
    "Could not drop staging table .*brickster_stage_"
  )
})

test_that("DBI deadlines stop polling after a slow submission and leave default writes unlimited", {
  con <- make_dbi_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$time <- 0
  state$polls <- 0L
  local_mocked_bindings(
    db_poll_time = function() state$time,
    db_sql_exec_query = function(...) {
      state$time <- state$time + 5
      list(statement_id = "sql-1", status = list(state = "PENDING"))
    },
    db_sql_exec_status = function(...) {
      state$polls <- state$polls + 1L
      list(statement_id = "sql-1", status = list(state = "SUCCEEDED"))
    },
    .package = "brickster"
  )
  expect_error(dbGetQuery(con, "SELECT 1", poll_timeout = 1), "sql-1.*PENDING")
  expect_error(dbExecute(con, "DELETE FROM t", poll_timeout = 1), "sql-1.*PENDING")
  expect_error(dbSendStatement(con, "DELETE FROM t", poll_timeout = 1), "sql-1.*PENDING")
  expect_identical(state$polls, 0L)
  expect_true(dbWriteTable(con, "t", data.frame(id = 1L), overwrite = TRUE))
  expect_identical(state$polls, 1L)
})

test_that("metadata and fetch timeouts keep the same result available to resume", {
  con <- make_dbi_test_con(disposition = "INLINE", show_progress = FALSE)
  response <- make_inline_test_result()$response
  state <- new.env(parent = emptyenv())
  state$time <- 0
  state$submits <- 0L
  local_mocked_bindings(
    db_poll_time = function() state$time,
    db_sql_exec_query = function(...) {
      state$submits <- state$submits + 1L
      list(statement_id = response$statement_id)
    },
    db_sql_exec_status = function(statement_id, ...) {
      expect_identical(statement_id, response$statement_id)
      state$time <- state$time + 2
      if (state$time > 4) return(response)
      list(status = list(state = "RUNNING"))
    },
    .package = "brickster"
  )
  res <- dbSendQuery(con, "SELECT id, label FROM t")
  withr::defer(dbClearResult(res))
  expect_error(dbColumnInfo(res, poll_timeout = 1), "stmt-inline.*RUNNING")
  expect_error(dbFetch(res, 1, poll_timeout = 1), "stmt-inline.*RUNNING")
  expect_true(dbIsValid(res))
  expect_false(dbHasCompleted(res))
  expect_equal(dbGetRowCount(res), 0)
  expect_identical(dbFetch(res, 1, poll_timeout = 5)$id, "0")
  expect_identical(state$submits, 1L)
})

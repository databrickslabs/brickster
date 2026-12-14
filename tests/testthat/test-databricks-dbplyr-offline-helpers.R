make_test_con <- function(disposition = "EXTERNAL_LINKS", show_progress = TRUE) {
  new(
    "DatabricksConnection",
    warehouse_id = "test_warehouse",
    host = "test_host",
    token = "test_token",
    catalog = "",
    schema = "",
    staging_volume = "",
    disposition = disposition,
    max_active_connections = 30,
    fetch_timeout = 300,
    show_progress = show_progress
  )
}

test_that("spark SQL translator handles Databricks-specific conditional, date, and aggregate branches", {
  con <- make_test_con()

  sql_if <- as.character(dbplyr::translate_sql(
    if_else(x > 0, 1L, 0L, -1L),
    con = con
  ))
  expect_match(sql_if, "IF\\(ISNULL", ignore.case = TRUE)

  sql_wday <- as.character(dbplyr::translate_sql(
    wday(x, label = TRUE, abbr = FALSE),
    con = con
  ))
  expect_match(sql_wday, "DATE_FORMAT", ignore.case = TRUE)
  expect_match(sql_wday, "EEEE")

  sql_floor_default <- as.character(dbplyr::translate_sql(
    floor_date(x, "unsupported_unit"),
    con = con
  ))
  expect_match(sql_floor_default, "DATE_TRUNC\\('day'", ignore.case = TRUE)

  sql_distinct_drop_na <- as.character(dbplyr::translate_sql(
    n_distinct(x, na.rm = TRUE),
    con = con,
    window = FALSE
  ))
  expect_match(sql_distinct_drop_na, "NANVL", ignore.case = TRUE)

  sql_weighted_mean <- as.character(dbplyr::translate_sql(
    weighted.mean(x, w),
    con = con,
    window = FALSE
  ))
  expect_match(sql_weighted_mean, "SUM\\(", ignore.case = TRUE)
  expect_match(sql_weighted_mean, "ISNULL", ignore.case = TRUE)
  expect_false(grepl("OVER", sql_weighted_mean, fixed = TRUE))
})

test_that("weighted means and paired statistics respect the selected window", {
  con <- make_test_con()
  sql <- as.character(dbplyr::translate_sql(
    weighted.mean(x, w), cor(x, y), cov(x, y),
    con = con, vars_group = "g", vars_order = "i", vars_frame = c(-1, 0)
  ))
  frame <- "OVER (PARTITION BY `g` ORDER BY `i` ROWS 1 PRECEDING)"
  expect_match(sql[[1]], paste0(frame, ", SUM("), fixed = TRUE)
  expect_true(endsWith(sql[[1]], paste0(frame, ")")))
  expect_match(sql[[2]], paste("CORR(`x`, `y`)", frame), fixed = TRUE)
  expect_match(sql[[3]], paste("COVAR_SAMP(`x`, `y`)", frame), fixed = TRUE)
})

test_that("sql_query_fields emits LIMIT 0 wrapper", {
  con <- make_test_con()
  out <- dbplyr::sql_query_fields(con, "SELECT * FROM some_table")
  expect_match(as.character(out), "SELECT \\* FROM \\(SELECT \\* FROM some_table\\) LIMIT 0")
})

test_that("sql_query_save covers temporary and persistent branches", {
  con <- make_test_con()

  local_mocked_bindings(
    generate_temp_name = function(prefix = "dbplyr_temp") paste0(prefix, "_fixed"),
    .package = "brickster"
  )
  temp_sql <- dbplyr::sql_query_save(con, "SELECT 1", "my_temp_view", temporary = TRUE)
  expect_match(temp_sql, "CREATE OR REPLACE TEMPORARY VIEW", ignore.case = TRUE)
  expect_match(temp_sql, "`my_temp_view_fixed`")

  table_sql <- dbplyr::sql_query_save(
    con = con,
    sql = "SELECT 1",
    name = DBI::SQL("`already_quoted`"),
    temporary = FALSE
  )

  expect_match(table_sql, "CREATE OR REPLACE TABLE", ignore.case = TRUE)
  expect_match(table_sql, "`already_quoted`")
})

test_that("saving and analyzing tables use the same qualified identifiers as DBI", {
  con <- make_test_con()
  names <- list(
    "sales.orders", DBI::Id(schema = "sales", table = "orders"),
    dbplyr::in_schema("sales", "orders"), DBI::SQL("`sales`.`orders`"),
    dbplyr::as_table_path(dbplyr::in_schema("sales", "orders"), con),
    dbplyr::ident_q("`sales`.`orders`")
  )
  purrr::walk(names, function(name) {
    sql <- dbplyr::sql_query_save(con, "SELECT 1", name, temporary = FALSE)
    expect_identical(sql, "CREATE OR REPLACE TABLE `sales`.`orders` AS SELECT 1")
    expect_identical(
      as.character(dbplyr::sql_table_analyze(con, name)),
      "ANALYZE TABLE `sales`.`orders` COMPUTE STATISTICS"
    )
  })
  sql <- dbplyr::sql_query_save(
    con, "SELECT 1", dbplyr::in_catalog("main", "sales", "orders"), temporary = FALSE
  )
  expect_identical(sql, "CREATE OR REPLACE TABLE `main`.`sales`.`orders` AS SELECT 1")
  expect_identical(
    dbplyr::sql_query_save(con, "SELECT 1", DBI::SQL("`existing`")),
    "CREATE OR REPLACE TEMPORARY VIEW `existing` AS SELECT 1"
  )
})

test_that("db_collect uses connection query disposition and progress default", {
  con <- make_test_con(disposition = "INLINE", show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$disposition <- NULL
  state$show_progress <- NULL

  local_mocked_bindings(
    dbGetQuery = function(conn, statement, show_progress = TRUE, ...) {
      state$disposition <- conn@disposition
      state$show_progress <- c(state$show_progress, show_progress)
      data.frame(v = c(1L, 2L, 3L))
    },
    .package = "brickster"
  )

  out <- dbplyr::db_collect(con, "SELECT * FROM tbl")
  out_override <- dbplyr::db_collect(
    con,
    "SELECT * FROM tbl",
    show_progress = TRUE
  )

  expect_identical(state$disposition, "INLINE")
  expect_identical(state$show_progress, c(FALSE, TRUE))
  expect_identical(out$v, c(1L, 2L, 3L))
  expect_identical(out_override$v, c(1L, 2L, 3L))
})

test_that("db_collect limits downloads and warns only when there are more rows", {
  con <- make_test_con(show_progress = FALSE)
  state <- new.env(parent = emptyenv())
  state$limits <- numeric()
  local_mocked_bindings(
    dbGetQuery = function(conn, statement, n, ...) {
      state$limits <- c(state$limits, n)
      data.frame(id = seq_len(min(3L, n)))
    },
    .package = "brickster"
  )

  expect_warning(out <- dbplyr::db_collect(con, "SELECT id FROM t", n = 2), "Only first 2")
  expect_identical(out$id, 1:2)
  expect_no_warning(dbplyr::db_collect(con, "SELECT id FROM t", n = 3))
  expect_no_warning(dbplyr::db_collect(con, "SELECT id FROM t", n = 2, warn_incomplete = FALSE))
  expect_identical(dbplyr::db_collect(con, "SELECT id FROM t", n = 0)$id, integer())
  expect_identical(state$limits, c(3, 4, 2, 0))
})

test_that("sql_query_save validates connection", {
  con <- make_test_con()

  expect_error(
    with_mocked_bindings(
      dbplyr::sql_query_save(
        con = con,
        sql = "SELECT 1",
        name = "x",
        temporary = TRUE
      ),
      dbIsValid = function(dbObj, ...) FALSE,
      .package = "DBI"
    ),
    "Connection is not valid"
  )
})

test_that("copy_to dispatches dbWriteTable for temporary and persistent modes", {
  con <- make_test_con()
  state <- new.env(parent = emptyenv())
  state$calls <- list()

  local_mocked_bindings(
    dbIsValid = function(dbObj, ...) TRUE,
    dbWriteTable = function(dest, name, value, overwrite, temporary, ...) {
      state$calls[[length(state$calls) + 1L]] <- list(
        name = name,
        overwrite = overwrite,
        temporary = temporary,
        nrow = nrow(value)
      )
      TRUE
    },
    .package = "DBI"
  )
  local_mocked_bindings(
    db_sql_query = function(...) data.frame(a = integer()),
    db_sql_exec_query = function(...) stop("Unexpected query submission"),
    .package = "brickster"
  )

  out_temp <- dplyr::copy_to(
    dest = con,
    df = data.frame(a = 1:2),
    name = "tmp_tbl",
    overwrite = TRUE,
    temporary = TRUE
  )
  expect_s3_class(out_temp, "tbl_dbi")

  out_persist <- dplyr::copy_to(
    dest = con,
    df = data.frame(a = 1:2),
    name = "sales.orders",
    overwrite = FALSE,
    temporary = FALSE
  )
  expect_s3_class(out_persist, "tbl_dbi")

  expect_identical(length(state$calls), 2L)
  expect_true(state$calls[[1]]$temporary)
  expect_false(state$calls[[2]]$temporary)
  expect_identical(state$calls[[1]]$nrow, 2L)
  expect_identical(state$calls[[2]]$name, "sales.orders")
  expect_match(as.character(dbplyr::sql_render(out_persist)), "`sales`.`orders`", fixed = TRUE)
  expect_identical(colnames(out_persist), "a")
})

test_that("copy_to rejects invalid destination connections", {
  con <- make_test_con()

  local_mocked_bindings(
    dbIsValid = function(dbObj, ...) FALSE,
    .package = "DBI"
  )

  expect_error(
    dplyr::copy_to(
      dest = con,
      df = data.frame(a = 1),
      name = "x",
      temporary = TRUE
    ),
    "Connection is not valid"
  )
})

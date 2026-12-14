#' DBI Interface for Databricks SQL Warehouses
#'
#' @description
#' This file implements a standard DBI interface for Databricks SQL warehouses,
#' built on top of the existing `db_sql_query()` infrastructure.
#'
#' @importFrom methods new setClass setMethod
#' @import DBI
#' @name databricks-dbi
NULL

# S4 Class Definitions --------------------------------------------------------
setClassUnion("characterOrNULL", c("character", "NULL"))

#' DBI Driver for Databricks
#' @export
setClass("DatabricksDriver", contains = "DBIDriver")

#' DBI Connection for Databricks
#' @export
setClass(
  "DatabricksConnection",
  contains = "DBIConnection",
  slots = list(
    warehouse_id = "character",
    host = "character",
    token = "characterOrNULL",
    catalog = "character",
    schema = "character",
    staging_volume = "character",
    disposition = "character",
    max_active_connections = "numeric",
    fetch_timeout = "numeric",
    show_progress = "logical",
    query_tags = "list"
  ),
  prototype = list(show_progress = TRUE, query_tags = list())
)

#' DBI Result for Databricks
#' @export
setClass(
  "DatabricksResult",
  contains = "DBIResult",
  slots = list(
    statement_id = "character",
    statement = "character",
    connection = "DatabricksConnection",
    completed = "logical",
    rows_fetched = "numeric",
    rows_affected = "numeric"
  ),
  prototype = list(rows_affected = -1)
)

# Driver Methods ---------------------------------------------------------------

#' Create Databricks SQL Driver
#'
#' @returns A DatabricksDriver object
#' @export
#' @examples
#' \dontrun{
#' drv <- DatabricksSQL()
#' con <- dbConnect(drv, warehouse_id = "your_warehouse_id")
#' }
DatabricksSQL <- function() {
  new("DatabricksDriver")
}


#' Show method for DatabricksDriver
#' @param object A DatabricksDriver object
#' @export
setMethod("show", "DatabricksDriver", function(object) {
  cat("<DatabricksDriver>\n")
})

# Connection Methods -----------------------------------------------------------

#' Connect to Databricks SQL Warehouse
#'
#' @details Provide either `warehouse_id` or `http_path`. When `http_path` is
#'   supplied, the warehouse ID is extracted from the `/warehouses/<id>` segment.
#'   Connections are stateless: connection-level `query_tags` are sent with each
#'   statement, including connection validation, metadata queries, and table
#'   writes. They do not create a server-side SQL session.
#' @param drv A DatabricksDriver object
#' @param warehouse_id Optional ID of the SQL warehouse to connect to
#' @param http_path Optional HTTP path for the SQL warehouse; if provided,
#'   the warehouse ID is extracted from this path
#' @param catalog Optional catalog name to use as default
#' @param schema Optional schema name to use as default
#' @param staging_volume Optional volume path for large dataset staging
#' @param disposition Query disposition mode to use by default for DBI query
#'   results. Use `"EXTERNAL_LINKS"` for large results or `"INLINE"` for
#'   smaller results that must avoid direct cloud-storage result downloads.
#' @param max_active_connections Maximum number of concurrent download
#' connections when fetching query results (default: 30)
#' @param fetch_timeout Timeout in seconds for downloading each result chunk
#' (default: 300)
#' @param show_progress If `TRUE`, show progress updates by default for DBI
#'   queries, dbplyr collection, and table writes (default: `TRUE`)
#' @param token Authentication token (defaults to db_token())
#' @param host Databricks workspace host (defaults to db_host())
#' @inheritParams db_sql_exec_query
#' @param ... Additional arguments (ignored)
#' @returns A DatabricksConnection object
#' @family DBI Methods
#' @export
setMethod(
  "dbConnect",
  "DatabricksDriver",
  function(
    drv,
    warehouse_id = NULL,
    http_path = NULL,
    catalog = NULL,
    schema = NULL,
    staging_volume = NULL,
    disposition = c("EXTERNAL_LINKS", "INLINE"),
    max_active_connections = 30,
    fetch_timeout = 300,
    show_progress = TRUE,
    token = db_token(),
    host = db_host(),
    ...,
    query_tags = NULL
  ) {
    disposition <- match.arg(disposition)

    # Validate required parameters
    if (
      !is.null(warehouse_id) &&
        nzchar(warehouse_id) &&
        !is.null(http_path) &&
        nzchar(http_path)
    ) {
      cli::cli_abort("Specify only one of {.arg warehouse_id} or {.arg http_path}")
    }

    if (is.null(warehouse_id) || !nzchar(warehouse_id)) {
      if (!is.null(http_path) && nzchar(http_path)) {
        warehouse_id <- warehouse_id_from_http_path(http_path)
      } else {
        cli::cli_abort(
          "{.arg warehouse_id} or {.arg http_path} must be provided and non-empty"
        )
      }
    }

    if (!is.numeric(max_active_connections) || max_active_connections <= 0) {
      cli::cli_abort("{.arg max_active_connections} must be a positive numeric value")
    }

    if (!is.numeric(fetch_timeout) || fetch_timeout <= 0) {
      cli::cli_abort("{.arg fetch_timeout} must be a positive numeric value")
    }

    db_assert_show_progress(show_progress)
    db_sql_format_query_tags(query_tags)

    # Validate connection by testing a simple query
    tryCatch(
      {
        test_result <- db_sql_query(
          warehouse_id = warehouse_id,
          statement = "SELECT 1 as test_connection",
          query_tags = query_tags,
          disposition = "INLINE",
          catalog = catalog,
          schema = schema,
          max_active_connections = max_active_connections,
          fetch_timeout = fetch_timeout,
          host = host,
          token = token,
          show_progress = FALSE
        )
      },
      error = function(e) {
        cli::cli_abort(
          "Failed to connect to warehouse {.val {warehouse_id}}.",
          parent = e,
          call = NULL
        )
      }
    )

    # Create connection object
    con <- new(
      "DatabricksConnection",
      warehouse_id = warehouse_id,
      host = host,
      token = token,
      catalog = catalog %||% "",
      schema = schema %||% "",
      staging_volume = staging_volume %||% "",
      disposition = disposition,
      max_active_connections = max_active_connections,
      fetch_timeout = fetch_timeout,
      show_progress = show_progress,
      query_tags = query_tags %||% list()
    )

    dbi_connection_opened(con)

    con
  }
)

#' Disconnect from Databricks
#' @param conn A DatabricksConnection object
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` (invisibly)
#' @export
setMethod("dbDisconnect", "DatabricksConnection", function(conn, ...) {
  # Databricks connections are stateless, so just return TRUE
  invisible(TRUE)
})

#' Check if connection is valid
#' @param dbObj A DatabricksConnection object
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` if connection is valid, `FALSE` otherwise
#' @export
setMethod("dbIsValid", "DatabricksConnection", function(dbObj, ...) {
  # Check if connection has required fields
  !is.null(dbObj@warehouse_id) &&
    nzchar(dbObj@warehouse_id) &&
    !is.null(dbObj@host) &&
    nzchar(dbObj@host)
})


#' Show method for DatabricksConnection
#' @param object A DatabricksConnection object
#' @export
setMethod("show", "DatabricksConnection", function(object) {
  cat("<DatabricksConnection>\n")
  cat("  Warehouse ID:", object@warehouse_id, "\n")
  cat("  Host:", object@host, "\n")
  if (nzchar(object@catalog)) {
    cat("  Catalog:", object@catalog, "\n")
  }
  if (nzchar(object@schema)) {
    cat("  Schema:", object@schema, "\n")
  }
  if (!is.null(object@staging_volume) && nzchar(object@staging_volume)) {
    cat("  Staging Volume:", object@staging_volume, "\n")
  }
  cat("  Disposition:", object@disposition, "\n")
  cat("  Max Active Connections:", object@max_active_connections, "\n")
  cat("  Fetch Timeout (s):", object@fetch_timeout, "\n")
  cat("  Show Progress:", object@show_progress, "\n")
})

# Query Methods ----------------------------------------------------------------

#' Send query to Databricks (asynchronous)
#' @param conn A DatabricksConnection object
#' @param statement SQL statement to execute
#' @param disposition Query disposition mode. Defaults to the connection's
#'   `disposition` setting.
#' @param query_tags Named list of execution-level query tags, as in
#'   [db_sql_exec_query()]. Defaults to the connection's tags. An explicitly
#'   supplied list replaces all connection tags for this statement only;
#'   `NULL` or `list()` omits tags for this statement.
#' @param ... Additional arguments (ignored)
#' @returns A DatabricksResult object
#' @family DBI Methods
#' @export
setMethod(
  "dbSendQuery",
  signature = c(conn = "DatabricksConnection", statement = "character"),
  function(conn, statement, disposition = conn@disposition, ...,
           query_tags = conn@query_tags) {
    db_assert_statement(statement)
    disposition <- match.arg(disposition, c("EXTERNAL_LINKS", "INLINE"))

    # Execute query asynchronously
    resp <- db_sql_exec_query(
      warehouse_id = conn@warehouse_id,
      statement = statement,
      query_tags = query_tags,
      catalog = if (nzchar(conn@catalog)) conn@catalog else NULL,
      schema = if (nzchar(conn@schema)) conn@schema else NULL,
      disposition = disposition,
      format = if (disposition == "INLINE") "JSON_ARRAY" else "ARROW_STREAM",
      wait_timeout = "0s", # Async execution
      host = conn@host,
      token = conn@token
    )

    # Create result object
    new(
      "DatabricksResult",
      statement_id = resp$statement_id,
      statement = statement,
      connection = conn,
      completed = FALSE,
      rows_fetched = 0
    )
  }
)

#' Execute SQL query and return results
#'
#' @param conn A DatabricksConnection object
#' @param statement SQL statement to execute
#' @param disposition Query disposition mode. Defaults to the connection's
#'   `disposition` setting.
#' @param show_progress If `TRUE`, show progress updates during query execution.
#'   Defaults to the connection's `show_progress` setting.
#' @param ... Additional arguments passed to underlying query execution
#' @inheritParams dbSendQuery,DatabricksConnection,character-method
#' @returns A data.frame with query results
#' @family DBI Methods
#' @export
setMethod(
  "dbGetQuery",
  signature = c(conn = "DatabricksConnection", statement = "character"),
  function(
    conn,
    statement,
    disposition = conn@disposition,
    show_progress = conn@show_progress,
    ...,
    query_tags = conn@query_tags
  ) {
    disposition <- match.arg(disposition, c("EXTERNAL_LINKS", "INLINE"))
    db_assert_show_progress(show_progress)

    # Detect schema discovery queries (LIMIT 0) and optimize them
    if (endsWith(trimws(statement), "LIMIT 0")) {
      # Force INLINE disposition and disable progress for schema queries
      disposition <- "INLINE"
      show_progress <- FALSE
    }

    # Use unified db_sql_query function
    db_sql_query(
      warehouse_id = conn@warehouse_id,
      statement = statement,
      query_tags = query_tags,
      catalog = if (nzchar(conn@catalog)) conn@catalog else NULL,
      schema = if (nzchar(conn@schema)) conn@schema else NULL,
      return_arrow = FALSE,
      disposition = disposition,
      max_active_connections = conn@max_active_connections,
      fetch_timeout = conn@fetch_timeout,
      host = conn@host,
      token = conn@token,
      show_progress = show_progress,
      ...
    )
  }
)

#' Send statement to Databricks
#' @details Waits for completion and raises SQL errors before returning.
#'   Use [DBI::dbGetRowsAffected()] for the warehouse's affected row count.
#'   Use [DBI::dbSendQuery()] for asynchronous queries that return data.
#' @param conn A DatabricksConnection object
#' @param statement SQL statement
#' @param ... Additional arguments (ignored)
#' @inheritParams dbSendQuery,DatabricksConnection,character-method
#' @returns A DatabricksResult object
#' @family DBI Methods
#' @export
setMethod(
  "dbSendStatement",
  signature = c(conn = "DatabricksConnection", statement = "character"),
  function(conn, statement, ..., query_tags = conn@query_tags) {
    db_assert_statement(statement)
    status <- db_execute_statement(conn, statement, "INLINE", query_tags)
    new(
      "DatabricksResult",
      statement_id = status$statement_id,
      statement = statement,
      connection = conn,
      completed = TRUE,
      rows_fetched = 0,
      rows_affected = db_statement_rows_affected(conn, status, statement)
    )
  }
)

# A SELECT can have exactly the same response as an UPDATE, including a
# column named num_affected_rows. Usually the first word is all we need.
db_statement_command <- function(statement) {
  leading <- regmatches(statement, regexpr("^\\s*([[:alpha:]]+|--|/[*])", statement))
  if (!length(leading)) return("")
  word <- toupper(trimws(leading))
  if (!word %in% c("WITH", "--", "/*")) return(word)

  patterns <- c(
    "--", "/[*]", "[*]/", # comment delimiters
    r"(\\.)",             # escaped character
    "[[:alnum:]_]+",      # word
    "[^ \t]"              # punctuation and line breaks
  )
  statement <- gsub("\r", "\n", statement, fixed = TRUE)
  tokens <- regmatches(statement, gregexpr(paste(patterns, collapse = "|"), statement))[[1L]]
  command <- purrr::reduce(
    tokens, db_statement_read_token,
    .init = list(comments = 0L, skip_until = "", parens = 0L, expect_command = TRUE)
  )
  if (is.character(command)) command else ""
}

db_statement_read_token <- function(state, token) {
  if (state$comments > 0L) {
    if (token == "/*") state$comments <- state$comments + 1L
    if (token == "*/") state$comments <- state$comments - 1L
  } else if (nzchar(state$skip_until)) {
    if (token == state$skip_until) state$skip_until <- ""
  } else if (token == "/*") {
    state$comments <- 1L
  } else if (token == "--") {
    state$skip_until <- "\n"
  } else if (token %in% c("'", '"', "`")) {
    state$skip_until <- token
  } else if (token == "(") {
    state$parens <- state$parens + 1L
  } else if (token == ")") {
    state$parens <- state$parens - 1L
    state$expect_command <- TRUE
  } else if (state$parens == 0L && token != "\n") {
    # After a closing parenthesis, a comma starts another CTE and
    # AS or MAX RECURSION LEVEL can follow a CTE's column list.
    word <- toupper(token)
    if (state$expect_command && !word %in% c("WITH", ",", "AS", "MAX")) {
      return(rlang::done(word))
    }
    state$expect_command <- FALSE
  }
  state
}

# DML returns a single summary row, even for a multi-row change.
db_statement_rows_affected <- function(conn, status, statement, default = -1) {
  n <- status$manifest$total_row_count %||% 0L
  if (n == 0) return(0L)
  if (n != 1) return(default)
  columns <- purrr::map_chr(status$manifest$schema$columns, "name")
  index <- match("num_affected_rows", columns)
  if (is.na(index)) return(default)
  if (!db_statement_command(statement) %in% c("INSERT", "UPDATE", "DELETE", "MERGE", "COPY")) {
    return(default)
  }
  if (identical(status$manifest$format, "ARROW_STREAM")) {
    # A leading comment or CTE can put a DML summary on the external path.
    # The change has already committed, so a download failure must not
    # encourage callers to retry the statement.
    return(tryCatch({
      row <- db_sql_fetch_results(
        status, row_limit = 1L, show_progress = FALSE,
        host = conn@host, token = conn@token, fetch_timeout = conn@fetch_timeout
      )
      as.numeric(row[[index]][[1L]])
    }, error = function(e) {
      cli::cli_warn("Statement succeeded, but the affected row count could not be retrieved.")
      -1
    }))
  }
  as.numeric(purrr::pluck(status, "result", "data_array", 1L, index, .default = -1))
}

#' Execute statement on Databricks
#' @param conn A DatabricksConnection object
#' @param statement SQL statement
#' @param ... Additional arguments (ignored)
#' @inheritParams dbSendQuery,DatabricksConnection,character-method
#' @returns The number of affected rows when reported, or `-1` if the
#'   summary cannot be retrieved. For other statements, the number of rows in
#'   the result set, including zero for a statement without a result.
#' @family DBI Methods
#' @export
setMethod(
  "dbExecute",
  signature = c(conn = "DatabricksConnection", statement = "character"),
  function(conn, statement, ..., query_tags = conn@query_tags) {
    db_assert_statement(statement)

    # Request small DML summaries inline. Keep arbitrary query results external.
    dml <- grepl("^\\s*(INSERT|UPDATE|DELETE|MERGE)\\b", statement, ignore.case = TRUE)
    mode <- if (dml) "INLINE" else "EXTERNAL_LINKS"
    status <- db_execute_statement(conn, statement, mode, query_tags)
    n <- status$manifest$total_row_count %||% 0L
    if (n <= .Machine$integer.max) n <- as.integer(n)
    db_statement_rows_affected(conn, status, statement, default = if (dml) -1 else n)
  }
)

db_execute_statement <- function(conn, statement, disposition, query_tags = conn@query_tags) {
  db_sql_exec_and_wait(
    warehouse_id = conn@warehouse_id,
    statement = statement,
    query_tags = query_tags,
    catalog = if (nzchar(conn@catalog)) conn@catalog else NULL,
    schema = if (nzchar(conn@schema)) conn@schema else NULL,
    disposition = disposition,
    format = if (disposition == "INLINE") "JSON_ARRAY" else "ARROW_STREAM",
    wait_timeout = "10s",
    host = conn@host,
    token = conn@token,
    show_progress = FALSE
  )
}

# Result Methods ---------------------------------------------------------------

#' Fetch results from Databricks query
#' @details INLINE results are fetched across chunks until `n` rows are
#'   available, or all result chunks have been fetched when `n = -1`.
#' @param res A DatabricksResult object
#' @param n Maximum number of rows to fetch (-1 for all rows)
#' @param show_progress If `TRUE`, show progress updates during result fetching.
#'   Defaults to the connection's `show_progress` setting.
#' @param ... Additional arguments (ignored)
#' @returns A data.frame with query results
#' @export
setMethod("dbFetch", "DatabricksResult", function(
  res,
  n = -1,
  show_progress = res@connection@show_progress,
  ...
) {
  db_assert_show_progress(show_progress)

  if (res@completed) {
    # Return empty data frame if already completed
    return(data.frame())
  }

  status <- db_sql_exec_poll_for_success(
    statement_id = res@statement_id,
    show_progress = show_progress,
    host = res@connection@host,
    token = res@connection@token
  )

  results <- db_sql_fetch_results(
    resp = status,
    return_arrow = FALSE,
    max_active_connections = res@connection@max_active_connections,
    fetch_timeout = res@connection@fetch_timeout,
    row_limit = if (n > 0) n else NULL,
    host = res@connection@host,
    token = res@connection@token,
    show_progress = show_progress
  )

  # Mark as completed and update rows fetched
  res@completed <- TRUE
  res@rows_fetched <- nrow(results)

  results
})

#' Check if query has completed
#' @param res A DatabricksResult object
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` if query is complete, `FALSE` otherwise
#' @export
setMethod("dbHasCompleted", "DatabricksResult", function(res, ...) {
  if (res@completed) {
    return(TRUE)
  }

  # Check current status
  status <- db_sql_exec_status(
    statement_id = res@statement_id,
    host = res@connection@host,
    token = res@connection@token
  )

  status$status$state %in% c("SUCCEEDED", "FAILED", "CANCELED", "CLOSED")
})

#' Clear result set
#' @param res A DatabricksResult object
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` (invisibly)
#' @export
setMethod("dbClearResult", "DatabricksResult", function(res, ...) {
  # Databricks automatically cleans up after a period of time
  # Mark as completed to prevent reuse
  res@completed <- TRUE
  invisible(TRUE)
})

#' Get SQL statement from result
#' @param res A DatabricksResult object
#' @param ... Additional arguments (ignored)
#' @returns The SQL statement as character
#' @export
setMethod("dbGetStatement", "DatabricksResult", function(res, ...) {
  res@statement
})

#' Get number of rows fetched
#' @param res A DatabricksResult object
#' @param ... Additional arguments (ignored)
#' @returns Number of rows fetched so far
#' @export
setMethod("dbGetRowCount", "DatabricksResult", function(res, ...) {
  res@rows_fetched
})

#' Get number of rows affected (not applicable for SELECT)
#' @param res A DatabricksResult object
#' @param ... Additional arguments (ignored)
#' @returns The affected row count reported by the warehouse, zero for
#'   statements without a result, or `-1` for a query or unknown count.
#' @family DBI Methods
#' @export
setMethod("dbGetRowsAffected", "DatabricksResult", function(res, ...) {
  res@rows_affected
})

#' Get column information from result
#' @param res A DatabricksResult object
#' @param ... Additional arguments (ignored)
#' @returns A data.frame with column names and types
#' @export
setMethod("dbColumnInfo", "DatabricksResult", function(res, ...) {
  # Get column info from the result metadata
  status <- db_sql_exec_status(
    statement_id = res@statement_id,
    host = res@connection@host,
    token = res@connection@token
  )

  if (status$status$state == "SUCCEEDED" && !is.null(status$manifest$schema)) {
    schema <- status$manifest$schema
    tibble::tibble(
      name = purrr::map_chr(schema$columns, "name"),
      type = purrr::map_chr(schema$columns, "type_name")
    )
  } else {
    tibble::tibble(name = character(0), type = character(0))
  }
})

#' Show method for DatabricksResult
#' @param object A DatabricksResult object
#' @export
setMethod("show", "DatabricksResult", function(object) {
  cat("<DatabricksResult>\n")
  cat(
    "  Statement:",
    substr(object@statement, 1, 50),
    if (nchar(object@statement) > 50) "..." else "",
    "\n"
  )
  cat("  Statement ID:", object@statement_id, "\n")
  cat("  Completed:", object@completed, "\n")
  cat("  Rows fetched:", object@rows_fetched, "\n")
})

# Table and Database Metadata Methods -----------------------------------------

#' List tables in Databricks catalog/schema
#' @param conn A DatabricksConnection object
#' @param ... Additional arguments (ignored)
#' @returns Character vector of table names
#' @export
setMethod("dbListTables", "DatabricksConnection", function(conn, ...) {
  db_assert_valid_conn(conn)

  # Use SQL query approach (standard for DBI drivers)
  sql <- if (nzchar(conn@catalog) && nzchar(conn@schema)) {
    paste0("SHOW TABLES IN ", conn@catalog, ".", conn@schema)
  } else if (nzchar(conn@schema)) {
    paste0("SHOW TABLES IN ", conn@schema)
  } else {
    "SHOW TABLES"
  }

  result <- dbGetQuery(conn, sql, disposition = "INLINE", show_progress = FALSE)

  # Extract table names from result
  if ("tableName" %in% names(result)) {
    result$tableName
  } else if ("table_name" %in% names(result)) {
    result$table_name
  } else {
    # Fallback to first column
    result[[1]]
  }
})

db_table_exists <- function(conn, name) {
  !is.null(db_table_description(conn, name))
}

db_table_description <- function(conn, name) {
  db_assert_valid_conn(conn)
  sql <- paste("DESCRIBE TABLE", db_table_identifier(conn, name))
  tryCatch(
    dbGetQuery(conn, sql, disposition = "INLINE", show_progress = FALSE),
    brickster_sql_error = function(e) {
      if (identical(e$sql_state, "42P01")) return(NULL)
      stop(e)
    }
  )
}

#' Check if table exists in Databricks
#' @param conn A DatabricksConnection object
#' @param name Table name to check. Use `schema.table`, `catalog.schema.table`
#'   or [DBI::Id()] for a qualified table name.
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` if the table exists or `FALSE` if the warehouse reports a
#'   missing table or view. Other errors, including permission failures, propagate.
#' @export
setMethod(
  "dbExistsTable",
  signature = c(conn = "DatabricksConnection", name = "character"),
  function(conn, name, ...) db_table_exists(conn, name)
)

#' Check if table exists (Id method)
#' @param conn A DatabricksConnection object
#' @param name Table name as Id object
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` if the table exists or `FALSE` if the warehouse reports a
#'   missing table or view. Other errors, including permission failures, propagate.
#' @export
setMethod(
  "dbExistsTable",
  signature = c(conn = "DatabricksConnection", name = "Id"),
  function(conn, name, ...) db_table_exists(conn, name)
)

#' Check if table exists (AsIs method)
#' @param conn A DatabricksConnection object
#' @param name Table name as AsIs object (from I())
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` if the table exists or `FALSE` if the warehouse reports a
#'   missing table or view. Other errors, including permission failures, propagate.
#' @export
setMethod(
  "dbExistsTable",
  signature = c(conn = "DatabricksConnection", name = "AsIs"),
  function(conn, name, ...) db_table_exists(conn, name)
)

#' Remove a Databricks table
#' @param conn A DatabricksConnection object
#' @param name Table name to remove
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` invisibly on success
#' @export
setMethod(
  "dbRemoveTable",
  signature = c(conn = "DatabricksConnection", name = "character"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    quoted_name <- db_table_identifier(conn, name)

    sql <- paste0("DROP TABLE ", quoted_name)
    dbExecute(conn, sql)
    invisible(TRUE)
  }
)

#' Remove a Databricks table (Id method)
#' @param conn A DatabricksConnection object
#' @param name Table name as Id object
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` invisibly on success
#' @export
setMethod(
  "dbRemoveTable",
  signature = c(conn = "DatabricksConnection", name = "Id"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    quoted_name <- db_table_identifier(conn, name)

    sql <- paste0("DROP TABLE ", quoted_name)
    dbExecute(conn, sql)
    invisible(TRUE)
  }
)

#' Remove a Databricks table (AsIs method)
#' @param conn A DatabricksConnection object
#' @param name Table name as AsIs object (from I())
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` invisibly on success
#' @export
setMethod(
  "dbRemoveTable",
  signature = c(conn = "DatabricksConnection", name = "AsIs"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    # Convert AsIs to character and use the character method
    char_name <- as.character(name)
    dbRemoveTable(conn, char_name)
  }
)

#' Read a Databricks table
#' @param conn A DatabricksConnection object
#' @param name Table name to read
#' @param ... Additional arguments passed to dbGetQuery
#' @returns A data.frame with table contents
#' @export
setMethod(
  "dbReadTable",
  signature = c(conn = "DatabricksConnection", name = "character"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    quoted_name <- db_table_identifier(conn, name)

    sql <- paste0("SELECT * FROM ", quoted_name)
    dbGetQuery(conn, sql, ...)
  }
)

#' Read a Databricks table (Id method)
#' @param conn A DatabricksConnection object
#' @param name Table name as Id object
#' @param ... Additional arguments passed to dbGetQuery
#' @returns A data.frame with table contents
#' @export
setMethod(
  "dbReadTable",
  signature = c(conn = "DatabricksConnection", name = "Id"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    quoted_name <- db_table_identifier(conn, name)

    sql <- paste0("SELECT * FROM ", quoted_name)
    dbGetQuery(conn, sql, ...)
  }
)

#' Read a Databricks table (AsIs method)
#' @param conn A DatabricksConnection object
#' @param name Table name as AsIs object (from I())
#' @param ... Additional arguments passed to dbGetQuery
#' @returns A data.frame with table contents
#' @export
setMethod(
  "dbReadTable",
  signature = c(conn = "DatabricksConnection", name = "AsIs"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    # Convert AsIs to character and use the character method
    char_name <- as.character(name)
    dbReadTable(conn, char_name, ...)
  }
)

#' Create an empty Databricks table
#' @param conn A DatabricksConnection object
#' @param name Table name to create
#' @param fields Either a named character vector of types or a data frame
#' @param row.names Ignored (included for DBI compatibility)
#' @param temporary If `TRUE`, create temporary table (NOT SUPPORTED - will error)
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` invisibly on success
#' @export
setMethod(
  "dbCreateTable",
  signature = c(conn = "DatabricksConnection", name = "character"),
  function(conn, name, fields, ..., row.names = NULL, temporary = FALSE) {
    db_assert_valid_conn(conn)

    if (temporary) {
      cli::cli_abort(
        "Temporary tables are not supported with the SQL Statement Execution API"
      )
    }

    quoted_name <- db_table_identifier(conn, name)
    fields_info <- db_prepare_create_table_fields(fields)
    db_create_table_from_data(
      conn,
      quoted_name,
      fields_info$value,
      fields_info$field_types
    )
    invisible(TRUE)
  }
)

#' Create an empty Databricks table (Id method)
#' @param conn A DatabricksConnection object
#' @param name Table name as Id object
#' @param fields Either a named character vector of types or a data frame
#' @param row.names Ignored (included for DBI compatibility)
#' @param temporary If `TRUE`, create temporary table (NOT SUPPORTED - will error)
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` invisibly on success
#' @export
setMethod(
  "dbCreateTable",
  signature = c(conn = "DatabricksConnection", name = "Id"),
  function(conn, name, fields, ..., row.names = NULL, temporary = FALSE) {
    db_assert_valid_conn(conn)

    if (temporary) {
      cli::cli_abort(
        "Temporary tables are not supported with the SQL Statement Execution API"
      )
    }

    quoted_name <- db_table_identifier(conn, name)
    fields_info <- db_prepare_create_table_fields(fields)
    db_create_table_from_data(
      conn,
      quoted_name,
      fields_info$value,
      fields_info$field_types
    )
    invisible(TRUE)
  }
)

#' Create an empty Databricks table (AsIs method)
#' @param conn A DatabricksConnection object
#' @param name Table name as AsIs object (from I())
#' @param fields Either a named character vector of types or a data frame
#' @param row.names Ignored (included for DBI compatibility)
#' @param temporary If `TRUE`, create temporary table (NOT SUPPORTED - will error)
#' @param ... Additional arguments (ignored)
#' @returns `TRUE` invisibly on success
#' @export
setMethod(
  "dbCreateTable",
  signature = c(conn = "DatabricksConnection", name = "AsIs"),
  function(conn, name, fields, ..., row.names = NULL, temporary = FALSE) {
    db_assert_valid_conn(conn)

    # Convert AsIs to character and use the character method
    char_name <- as.character(name)
    dbCreateTable(conn, char_name, fields, temporary = temporary, ...)
  }
)

#' Get connection information
#' @param dbObj A DatabricksConnection object
#' @param ... Additional arguments (ignored)
#' @returns A list with connection details
#' @export
setMethod("dbGetInfo", "DatabricksConnection", function(dbObj, ...) {
  list(
    db.version = "Databricks SQL",
    dbname = paste0(
      dbObj@catalog,
      if (nzchar(dbObj@catalog) && nzchar(dbObj@schema)) "." else "",
      dbObj@schema
    ),
    username = NA_character_,
    host = dbObj@host,
    port = NA_integer_,
    warehouse_id = dbObj@warehouse_id,
    disposition = dbObj@disposition,
    show_progress = dbObj@show_progress,
    query_tags = dbObj@query_tags
  )
})

#' List column names of a Databricks table
#' @param conn A DatabricksConnection object
#' @param name Table name to describe
#' @param ... Additional arguments (ignored)
#' @returns Character vector of column names
#' @export
setMethod(
  "dbListFields",
  signature = c(conn = "DatabricksConnection", name = "character"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    quoted_name <- db_table_identifier(conn, name)

    # DESCRIBE TABLE also returns partition and clustering rows
    sql <- paste0("SELECT * FROM ", quoted_name, " LIMIT 0")
    result <- db_sql_query(
      warehouse_id = conn@warehouse_id,
      statement = sql,
      query_tags = conn@query_tags,
      catalog = if (nzchar(conn@catalog)) conn@catalog else NULL,
      schema = if (nzchar(conn@schema)) conn@schema else NULL,
      return_arrow = FALSE,
      disposition = "INLINE",
      max_active_connections = conn@max_active_connections,
      fetch_timeout = conn@fetch_timeout,
      host = conn@host,
      token = conn@token,
      show_progress = FALSE
    )

    names(result)
  }
)

#' List column names of a Databricks table (AsIs method)
#' @param conn A DatabricksConnection object
#' @param name Table name as AsIs object (from I())
#' @param ... Additional arguments (ignored)
#' @returns Character vector of column names
#' @export
setMethod(
  "dbListFields",
  signature = c(conn = "DatabricksConnection", name = "AsIs"),
  function(conn, name, ...) {
    db_assert_valid_conn(conn)

    # Convert AsIs to character and use the character method
    char_name <- as.character(name)
    dbListFields(conn, char_name)
  }
)

# Transaction methods (not supported)
#' Begin transaction (not supported)
#' @param conn A DatabricksConnection object
#' @param ... Additional arguments (ignored)
#' @returns Always throws an error (transactions not supported)
#' @export
setMethod("dbBegin", "DatabricksConnection", function(conn, ...) {
  cli::cli_abort("Transactions are not supported")
})

#' Commit transaction (not supported)
#' @param conn A DatabricksConnection object
#' @param ... Additional arguments (ignored)
#' @returns Always throws an error (transactions not supported)
#' @export
setMethod("dbCommit", "DatabricksConnection", function(conn, ...) {
  cli::cli_abort("Transactions are not supported")
})

#' Rollback transaction (not supported)
#' @param conn A DatabricksConnection object
#' @param ... Additional arguments (ignored)
#' @returns Always throws an error (transactions not supported)
#' @export
setMethod("dbRollback", "DatabricksConnection", function(conn, ...) {
  cli::cli_abort("Transactions are not supported")
})

# Additional utility methods

#' Assert that a connection is valid
#' @keywords internal
db_assert_valid_conn <- function(conn) {
  if (!dbIsValid(conn)) {
    cli::cli_abort("Connection is not valid")
  }
}

#' Assert that a statement is provided
#' @keywords internal
db_assert_statement <- function(statement) {
  if (missing(statement) || is.null(statement) || !nzchar(trimws(statement))) {
    cli::cli_abort("{.arg statement} must be provided and non-empty")
  }
}

#' Assert that a progress flag is valid
#' @keywords internal
db_assert_show_progress <- function(show_progress) {
  if (
    !is.logical(show_progress) ||
      length(show_progress) != 1L ||
      is.na(show_progress)
  ) {
    cli::cli_abort("{.arg show_progress} must be `TRUE` or `FALSE`.")
  }
}

#' Extract warehouse ID from an http_path
#' @keywords internal
warehouse_id_from_http_path <- function(http_path) {
  if (is.null(http_path) || !nzchar(http_path)) {
    cli::cli_abort("{.arg http_path} must be provided and non-empty")
  }

  sub("^/sql/1\\.0/warehouses/", "", http_path)
}

db_table_identifier <- function(conn, name) {
  if (inherits(name, "Id")) return(dbQuoteIdentifier(conn, name))
  if (length(name) != 1L || is.na(name) || !nzchar(trimws(name))) {
    cli::cli_abort("{.arg name} must be a single non-empty table name.")
  }
  if (inherits(name, "SQL")) return(name)

  # Accept fully quoted table paths, including escaped backticks.
  if (grepl("^`([^`]|``)+`(\\.`([^`]|``)+`){0,2}$", name)) {
    return(DBI::SQL(name))
  }
  name <- sub('^"(.*)"$', '\\1', as.character(name))
  # Only table methods can interpret two parts as schema.table. dbplyr
  # also calls dbQuoteIdentifier() on column names such as "price.usd".
  if (grepl("^[^.]+\\.[^.]+$", name)) {
    parts <- strsplit(name, ".", fixed = TRUE)[[1]]
    return(dbQuoteIdentifier(conn, DBI::Id(schema = parts[[1]], table = parts[[2]])))
  }
  dbQuoteIdentifier(conn, name)
}

# Check whether an R column represents Databricks binary values.
db_is_binary_column <- function(x) {
  if (inherits(x, "blob") || is.raw(x)) {
    return(TRUE)
  }

  is.list(x) &&
    purrr::every(x, \(value) is.raw(value) || is.null(value)) &&
    purrr::some(x, is.raw)
}

# Resolve the shape once for the entire column. A batch containing only
# nulls or singleton arrays still needs the same schema as the other batches.
db_sql_column <- function(x, target = "", nested = FALSE) {
  if (is.data.frame(x)) return(db_sql_struct(x, target))
  if (inherits(x, "POSIXlt")) x <- as.character(x)
  array <- grepl("^\\s*ARRAY\\s*<", target, ignore.case = TRUE)
  dims <- dim(x)
  if (length(dims) > 1L && (array || !is.matrix(x) || ncol(x) != 1L)) {
    # R stores matrices by column. Each SQL array represents one input row.
    values <- as.vector(aperm(x, rev(seq_along(dims))))
    return(purrr::reduce(rev(seq_along(dims)[-1L]), function(column, i) {
      db_sql_array(column, rep.int(dims[[i]], prod(dims[seq_len(i - 1L)])))
    }, .init = db_sql_column(values)))
  }
  if (db_is_binary_column(x)) return(list(type = "BINARY", values = x))

  if (is.list(x)) {
    nulls <- purrr::map_lgl(x, is.null)
    items <- x[!nulls]
    records <- purrr::map_lgl(items, \(item) {
      is.list(item) && !inherits(item, c("data.frame", "POSIXlt")) && !is.null(names(item))
    })
    # Keep legacy scalar cells, including a mix of 1L and list(2L).
    # Consistently named records still infer STRUCT for new tables.
    if (all(lengths(items) == 1L) && !purrr::some(items, is.data.frame)) {
      string <- grepl("^\\s*(STRING|VARCHAR|CHAR)\\b", target, ignore.case = TRUE)
      if (string || (!nested && !array && !all(records) && purrr::every(items, db_is_scalar_cell))) {
        return(list(type = "STRING", values = x))
      }
    }
    if (any(records)) {
      if (!all(records) || !purrr::every(items, db_valid_struct_fields)) {
        cli::cli_abort("Use named lists with distinct field names or {.code NULL} for each struct.")
      }
      keys <- unique(unlist(purrr::map(items, names), use.names = FALSE))
      fields <- purrr::map(rlang::set_names(keys), \(key) purrr::map(x, \(item) item[[key]]))
      return(db_sql_struct(fields, target, nulls))
    }
    if (array || purrr::some(items, \(item) is.list(item) || length(item) != 1L)) {
      values <- db_combine_sql_values(x)
      sizes <- purrr::map_int(x, NROW)
      element_type <- if (array) sub("^[^<]*<(.*)>.*$", "\\1", target) else ""
      elements <- db_sql_column(values, element_type, nested = TRUE)
      return(db_sql_array(elements, sizes, nulls))
    }
    # Scalar list columns historically store strings. Within a struct or
    # array the individual scalars instead define the nested field's type.
    if (nested && length(items)) {
      values <- db_combine_sql_values(purrr::map(x, \(item) item %||% NA))
      return(db_sql_column(values))
    }
  }

  type <- switch(
    class(x)[1],
    logical = "BOOLEAN",
    integer = "INT",
    numeric = "DOUBLE",
    character = "STRING",
    Date = "DATE",
    POSIXct = "TIMESTAMP",
    "STRING"
  )
  list(type = type, values = x)
}

db_is_scalar_cell <- function(x) {
  if (!is.list(x) || inherits(x, "POSIXlt")) return(TRUE)
  is.atomic(x[[1L]]) && length(x[[1L]]) == 1L
}

db_combine_sql_values <- function(x) {
  tryCatch(
    purrr::list_c(x),
    error = function(e) {
      cli::cli_abort("Use compatible types within each array or struct field.", parent = e)
    }
  )
}

db_sql_array <- function(elements, sizes, nulls = NULL) {
  list(
    type = paste0("ARRAY<", elements$type, ">"),
    elements = elements,
    offsets = c(0L, cumsum(sizes)),
    nulls = nulls
  )
}

db_valid_struct_fields <- function(fields) {
  length(fields) > 0L && rlang::is_named(fields) && !anyDuplicated(tolower(names(fields)))
}

db_sql_struct <- function(fields, target, nulls = NULL) {
  if (!db_valid_struct_fields(fields)) {
    cli::cli_abort("Provide at least one struct field and give each field a distinct name.")
  }

  # Delta matches nested fields by position, even for INSERT BY NAME.
  if (grepl("^\\s*STRUCT\\s*<", target, ignore.case = TRUE)) {
    types <- db_struct_field_types(target)
    positions <- match(tolower(names(types)), tolower(names(fields)))
    extra <- names(fields)[!seq_along(fields) %in% positions]
    if (length(extra)) {
      cli::cli_abort("The destination struct has no field named {.val {extra}}. Check the field names.")
    }
    columns <- purrr::map2(types, positions, function(type, i) {
      if (is.na(i)) return(list(type = type, missing = TRUE))
      db_sql_column(fields[[i]], type, nested = !is.null(nulls))
    })
  } else {
    columns <- purrr::map(fields, db_sql_column, nested = !is.null(nulls))
  }
  types <- paste(db_quote_identifier_parts(names(columns)), purrr::map_chr(columns, "type"),
                 sep = ":", collapse = ", ")
  list(type = paste0("STRUCT<", types, ">"), fields = columns, nulls = nulls)
}

db_struct_field_types <- function(type) {
  # Split only at top-level commas. Nested types, decimal precision and
  # quoted field names can all contain commas.
  body <- sub("^[^<]*<(.*)>.*$", "\\1", type)
  tokens <- gregexpr("`(?:``|[^`])*`|'(?:''|[^'])*'|[<>(),]", body, perl = TRUE)
  marks <- regmatches(body, tokens)[[1L]]
  depth <- cumsum(marks %in% c("<", "(")) - cumsum(marks %in% c(">", ")"))
  commas <- tokens[[1L]][marks == "," & depth == 0L]
  fields <- trimws(substring(body, c(1L, commas + 1L), c(commas - 1L, nchar(body))))
  pattern <- "^(`(?:``|[^`])+`|[^:[:space:]]+)\\s*:?\\s*(.+)$"
  keys <- sub(pattern, "\\1", fields, perl = TRUE)
  keys <- gsub("``", "`", sub("^`(.*)`$", "\\1", keys), fixed = TRUE)
  types <- setNames(sub(pattern, "\\2", fields, perl = TRUE), keys)
  if (!db_valid_struct_fields(types) || any(types == fields)) {
    cli::cli_abort("Cannot match fields in {.val {type}}. Check the destination struct definition.")
  }
  types
}

#' Map R data types to Databricks SQL types
#' @param dbObj A DatabricksConnection object
#' @param obj A data frame or list of R columns. Multi-column matrices and
#'   lists of vectors map to `ARRAY`. Data frame columns and named records
#'   map to `STRUCT`. Lists of raw vectors map to `BINARY`. Plain lists of
#'   scalar values keep their existing `STRING` mapping.
#' @param ... Additional arguments (ignored)
#' @returns Character vector of SQL type names
#' @family DBI table writes
#' @export
setMethod("dbDataType", "DatabricksConnection", function(dbObj, obj, ...) {
  purrr::map_chr(obj, \(x) db_sql_column(x)$type)
})

#' Prepare fields for CREATE TABLE
#' @keywords internal
db_prepare_create_table_fields <- function(fields) {
  if (missing(fields) || is.null(fields)) {
    cli::cli_abort("{.arg fields} must be provided")
  }

  if (is.data.frame(fields)) {
    if (ncol(fields) == 0) {
      cli::cli_abort("{.arg fields} must contain at least one column")
    }
    list(value = fields, field_types = NULL)
  } else if (is.character(fields)) {
    if (length(fields) == 0) {
      cli::cli_abort("{.arg fields} must contain at least one column")
    }
    field_names <- names(fields)
    if (
      is.null(field_names) ||
        any(is.na(field_names) | !nzchar(field_names))
    ) {
      cli::cli_abort(
        "{.arg fields} must be a named character vector when provided as character"
      )
    }
    empty_cols <- purrr::map(fields, \(type) logical(0))
    value <- as.data.frame(empty_cols, check.names = FALSE)
    list(value = value, field_types = fields)
  } else {
    cli::cli_abort("{.arg fields} must be a data frame or named character vector")
  }
}

# Identifier Quoting Methods ----------------------------------------------------

# Column names and individual Id components can contain literal dots.
db_quote_identifier_parts <- function(x) {
  if (anyNA(x)) cli::cli_abort("Identifiers cannot be missing.")
  paste0("`", gsub("`", "``", x, fixed = TRUE), "`")
}

#' Quote identifiers for Databricks SQL
#' @param conn A DatabricksConnection object
#' @param x Character vector of identifiers to quote. Three-part names are
#'   interpreted as `catalog.schema.table`. Use [DBI::Id()] to specify
#'   components explicitly, including names that contain literal dots.
#' @param ... Additional arguments (ignored)
#' @returns SQL object with quoted identifiers
#' @export
setMethod(
  "dbQuoteIdentifier",
  signature("DatabricksConnection", "character"),
  function(conn, x, ...) {
    quoted <- purrr::map_chr(x, function(identifier) {
      if (grepl("^[^.]+\\.[^.]+\\.[^.]+$", identifier)) {
        parts <- strsplit(identifier, ".", fixed = TRUE)[[1]]
        paste(db_quote_identifier_parts(parts), collapse = ".")
      } else {
        db_quote_identifier_parts(identifier)
      }
    })
    DBI::SQL(quoted)
  }
)

#' Quote SQL objects (passthrough)
#' @param conn A DatabricksConnection object
#' @param x SQL object (already quoted)
#' @param ... Additional arguments (ignored)
#' @returns The SQL object unchanged
#' @export
setMethod(
  "dbQuoteIdentifier",
  signature("DatabricksConnection", "SQL"),
  function(conn, x, ...) {
    # SQL objects are already quoted
    x
  }
)

#' Quote complex identifiers (schema.table)
#' @param conn A DatabricksConnection object
#' @param x Id object with catalog/schema/table components
#' @param ... Additional arguments (ignored)
#' @returns SQL object with quoted identifier components
#' @export
setMethod(
  "dbQuoteIdentifier",
  signature("DatabricksConnection", "Id"),
  function(conn, x, ...) {
    DBI::SQL(paste(db_quote_identifier_parts(x@name), collapse = "."))
  }
)

# Write Methods ----------------------------------------------------------------

db_write_table <- function(
  conn,
  name,
  value,
  overwrite = FALSE,
  append = FALSE,
  row.names = FALSE,
  temporary = FALSE,
  field.types = NULL,
  staging_volume = NULL,
  show_progress = conn@show_progress,
  ...
) {
  if ("progress" %in% names(list(...))) {
    cli::cli_abort("Argument {.arg progress} is not supported; use {.arg show_progress}.")
  }
  db_assert_valid_conn(conn)
  db_assert_show_progress(show_progress)
  if (overwrite && append) {
    cli::cli_abort("Cannot specify both {.code overwrite = TRUE} and {.code append = TRUE}")
  }
  if (temporary) {
    cli::cli_abort("Temporary tables are not supported with the SQL Statement Execution API")
  }
  if (nrow(value) == 0L) {
    cli::cli_abort("Cannot write empty data frame")
  }

  if (inherits(name, "AsIs")) {
    name <- as.character(name)
  }
  if (row.names) {
    # Preserve the column names used by the two existing DBI methods.
    row_column <- if (inherits(name, "Id")) "row_names" else ".row_names"
    if (row_column %in% names(value)) {
      cli::cli_abort("Cannot preserve row names: column {.val {row_column}} already exists")
    }
    rows <- setNames(list(rownames(value)), row_column)
    value <- tibble::add_column(value, !!!rows, .before = 1)
  }

  if (!append && !is.null(field.types)) {
    if (!is.character(field.types) || !rlang::is_named(field.types) ||
        anyNA(field.types) || any(!nzchar(trimws(field.types)))) {
      cli::cli_abort("{.arg field.types} must be a named character vector of non-empty SQL types.")
    }
    if (anyDuplicated(names(field.types)) || any(!names(field.types) %in% names(value))) {
      cli::cli_abort("Each name in {.arg field.types} must match a column in {.arg value} and occur only once.")
    }
  }

  quoted_name <- db_table_identifier(conn, name)
  staging_volume <- staging_volume %||% conn@staging_volume
  if (!overwrite) {
    if (append && !nzchar(staging_volume) &&
        purrr::some(value, \(x) is.list(x) || is.matrix(x))) {
      # Reuse the existence lookup to align nested values with the destination.
      info <- db_table_description(conn, name)
      table_exists <- !is.null(info)
      if (table_exists) {
        if (!all(c("col_name", "data_type") %in% names(info))) {
          cli::cli_abort("Cannot read the destination schema. Check the result of DESCRIBE TABLE.")
        }
        field.types <- setNames(as.character(info$data_type), as.character(info$col_name))
      }
    } else {
      table_exists <- dbExistsTable(conn, name)
    }
    if (table_exists && !append) {
      cli::cli_abort("Table {quoted_name} already exists. Use overwrite = TRUE or append = TRUE")
    }
    if (!table_exists && append) {
      cli::cli_abort(c(
        "Table {.val {quoted_name}} does not exist.",
        "i" = "Use {.fn dbWriteTable} to create it first."
      ))
    }
  }

  if (db_should_use_volume_method(value, staging_volume)) {
    db_write_table_volume(
      conn, quoted_name, value, staging_volume,
      append = append, show_progress = show_progress,
      field.types = field.types, overwrite = overwrite
    )
  } else {
    db_write_table_standard(
      conn, quoted_name, value, overwrite, append, field.types,
      show_progress = show_progress
    )
  }

  invisible(TRUE)
}

#' Write a data frame to Databricks table
#' @param conn A DatabricksConnection object
#' @param name Table name (character, Id, or SQL)
#' @param value Data frame to write. Inline writes store multi-column
#'   matrices and lists of vectors as `ARRAY`, and data frame columns and
#'   named list records as `STRUCT`. Use `NULL` for a missing array and
#'   a typed empty vector such as `integer()` for an empty array. Lists of
#'   scalars remain strings and lists of raw vectors remain binary. For
#'   all-singleton arrays, declare the column in `field.types` when creating
#'   the table. Appends use the destination schema to order struct fields.
#' @param overwrite If `TRUE`, replace the destination in one statement.
#'   With explicit `field.types`, this first loads a managed staging table
#'   in the same schema and replaces the target with a `DEEP CLONE`. This
#'   requires table creation privileges, clone support and extra storage.
#'   The staging table is dropped on exit.
#' @param append If `TRUE`, append to existing table
#' @param row.names If `TRUE`, preserve row names as a column
#' @param temporary If `TRUE`, create temporary table (NOT SUPPORTED - will error)
#' @inheritParams db_write_table_volume
#' @param staging_volume Optional volume path for large dataset staging
#' @param show_progress If `TRUE`, show progress updates while writing.
#'   Defaults to the connection's `show_progress` setting.
#' @param ... Additional arguments.
#' @returns `TRUE` invisibly on success
#' @family DBI table writes
#' @export
setMethod(
  "dbWriteTable",
  signature = c("DatabricksConnection", "character", "data.frame"),
  db_write_table
)

#' Write a data frame to Databricks table (Id method)
#' @param conn A DatabricksConnection object
#' @param name Table name as Id object
#' @inheritParams dbWriteTable,DatabricksConnection,character,data.frame-method
#' @param overwrite If `TRUE`, replace the destination in one statement.
#'   With explicit `field.types`, this first loads a managed staging table
#'   in the same schema and replaces the target with a `DEEP CLONE`. This
#'   requires table creation privileges, clone support and extra storage.
#'   The staging table is dropped on exit.
#' @param append If `TRUE`, append to existing table
#' @param row.names If `TRUE`, preserve row names as a column
#' @param temporary If `TRUE`, create temporary table (NOT SUPPORTED - will error)
#' @inheritParams db_write_table_volume
#' @param staging_volume Optional volume path for large dataset staging
#' @param show_progress If `TRUE`, show progress updates while writing.
#'   Defaults to the connection's `show_progress` setting.
#' @param ... Additional arguments.
#' @returns `TRUE` invisibly on success
#' @family DBI table writes
#' @export
setMethod(
  "dbWriteTable",
  signature = c("DatabricksConnection", "Id", "data.frame"),
  db_write_table
)

#' Write table to Databricks (AsIs name signature)
#' @param conn DatabricksConnection object
#' @param name Table name as AsIs object (from I())
#' @inheritParams dbWriteTable,DatabricksConnection,character,data.frame-method
#' @param overwrite If `TRUE`, replace the destination in one statement.
#'   With explicit `field.types`, this first loads a managed staging table
#'   in the same schema and replaces the target with a `DEEP CLONE`. This
#'   requires table creation privileges, clone support and extra storage.
#'   The staging table is dropped on exit.
#' @param append If `TRUE`, append to existing table
#' @param row.names If `TRUE`, preserve row names as a column
#' @param temporary If `TRUE`, create temporary table (NOT SUPPORTED - will error)
#' @inheritParams db_write_table_volume
#' @param staging_volume Optional volume path for large dataset staging
#' @param show_progress If `TRUE`, show progress updates while writing.
#'   Defaults to the connection's `show_progress` setting.
#' @param ... Additional arguments.
#' @returns `TRUE` invisibly on success
#' @family DBI table writes
#' @export
setMethod(
  "dbWriteTable",
  signature = c("DatabricksConnection", "AsIs", "data.frame"),
  db_write_table
)

#' Write table using standard SQL approach
#' @keywords internal
db_write_table_standard <- function(
  conn,
  quoted_name,
  value,
  overwrite,
  append,
  field.types,
  show_progress = TRUE
) {
  if (show_progress) {
    cli::cli_progress_step(
      if (append) "Appending data to table" else "Creating table"
    )
  }

  columns <- db_sql_columns(value, field.types)
  source <- paste("VALUES", db_generate_typed_values_sql(value, columns))
  types <- NULL
  if (!append) {
    types <- purrr::map_chr(columns, "type")
    if (length(field.types)) types[names(field.types)] <- field.types
  }
  if (overwrite && !length(field.types)) {
    # Cast each column once so all-NULL columns also keep their R types.
    projections <- paste0(
      "CAST(col", seq_along(value), " AS ", types, ") AS ",
      db_quote_identifier_parts(names(value)), collapse = ", "
    )
    sql <- paste("CREATE OR REPLACE TABLE", quoted_name, "AS SELECT", projections, "FROM", source)
    db_execute_statement(conn, sql, "INLINE")
  } else {
    db_insert_table_data(conn, quoted_name, value, types, source, append, overwrite)
  }

  if (show_progress) {
    cli::cli_progress_done()
  }
}

# A cast in CREATE TABLE AS SELECT drops CHAR and VARCHAR length limits.
# Load an explicit schema before replacing the destination, and drop only
# a staging table whose creation succeeded in this call.
db_insert_table_data <- function(conn, quoted_name, value, field.types, source, append, overwrite) {
  target <- quoted_name
  if (overwrite) {
    prefix <- sub("(`([^`]|``)+`|[^.`]+)$", "", as.character(quoted_name))
    stage <- fs::path_file(fs::file_temp(pattern = "brickster_stage_"))
    target <- paste0(prefix, db_quote_identifier_parts(stage))
  }

  if (!append) {
    db_create_table_from_data(conn, target, value, field.types)
    if (overwrite) {
      on.exit(tryCatch(
        dbExecute(conn, paste("DROP TABLE IF EXISTS", target)),
        error = function(e) {
          cli::cli_warn("Could not drop staging table {target}. Remove it manually. {conditionMessage(e)}")
        }
      ), add = TRUE)
    }
  }

  columns <- paste(db_quote_identifier_parts(names(value)), collapse = ", ")
  insert <- paste0("INSERT INTO ", target, " (", columns, ") ", source)
  db_execute_statement(conn, insert, "INLINE")
  if (overwrite) {
    dbExecute(conn, paste("CREATE OR REPLACE TABLE", quoted_name, "DEEP CLONE", target))
  }
}

#' Create table from data frame structure
#' @keywords internal
db_create_table_from_data <- function(
  conn,
  quoted_name,
  value,
  field.types
) {
  # Generate column definitions
  if (is.null(field.types)) {
    # Use automatic type mapping for each column
    col_types <- dbDataType(conn, value)
  } else {
    # Use provided types
    col_types <- field.types[names(value)]
    # Fill missing types with automatic mapping
    missing_types <- is.na(col_types)
    if (any(missing_types)) {
      col_types[missing_types] <- dbDataType(conn, value[missing_types])
    }
  }

  # Build column definitions
  col_names <- db_quote_identifier_parts(names(value))
  col_defs <- paste(col_names, col_types, collapse = ", ")

  create_sql <- paste0("CREATE TABLE ", quoted_name, " (", col_defs, ")")
  dbExecute(conn, create_sql)
}


db_sql_columns <- function(data, field.types = NULL) {
  if (is.null(field.types)) return(purrr::map(data, db_sql_column))
  types <- field.types[match(tolower(names(data)), tolower(names(field.types)))]
  purrr::map2(data, types, db_sql_column)
}

#' Generate type-aware VALUES SQL from data frame
#' @keywords internal
db_generate_typed_values_sql <- function(data, columns = db_sql_columns(data)) {
  n <- nrow(data)
  if (!n) return("")
  if (!ncol(data)) cli::cli_abort("Inline writes require at least one column.")
  if (purrr::some(data, \(x) NROW(x) != n)) {
    cli::cli_abort("Ensure every column has the same number of rows as the data frame.")
  }

  # All batches still form one SQL statement so rows commit together.
  batch_size <- min(4096L, max(1L, 32768L %/% ncol(data)))
  batches <- purrr::map_chr(seq.int(1L, n, by = batch_size), function(first) {
    last <- min(first + batch_size - 1L, n)
    values <- purrr::map(columns, db_sql_column_rows, first = first, last = last)
    db_join_sql_columns(values, "(", collapse = ", ")
  })
  paste(batches, collapse = ", ")
}

db_sql_column_rows <- function(column, first, last) {
  if (isTRUE(column$missing)) return(rep.int("NULL", last - first + 1L))
  if (!is.null(column$fields)) {
    fields <- purrr::imap(column$fields, function(field, name) {
      paste0(db_escape_string_literal(name), ", ", db_sql_column_rows(field, first, last))
    })
    out <- db_join_sql_columns(fields, "named_struct(")
  } else if (!is.null(column$elements)) {
    # Format the contiguous range of elements once, then group them by row.
    offsets <- column$offsets[first:(last + 1L)]
    start <- offsets[[1L]]
    end <- offsets[[length(offsets)]]
    if (end > start) {
      values <- db_sql_column_rows(column$elements, start + 1L, end)
    }
    out <- purrr::map2_chr(offsets[-length(offsets)] - start, diff(offsets), function(i, n) {
      if (!n) return("array()")
      paste0("array(", paste(values[i + seq_len(n)], collapse = ", "), ")")
    })
  } else {
    x <- column$values
    if (first > 1L || last < length(x)) x <- x[first:last]
    return(db_format_sql_column(x, column$type == "BINARY"))
  }
  if (!is.null(column$nulls)) out[column$nulls[first:last]] <- "NULL"
  out
}

db_join_sql_columns <- function(columns, prefix, collapse = NULL) {
  # Interleave separators and columns to avoid a second copy of each row.
  parts <- rep(list(", "), 2L * length(columns) + 1L)
  parts[2L * seq_along(columns)] <- columns
  parts[[1L]] <- prefix
  parts[[length(parts)]] <- ")"
  do.call(paste0, c(parts, list(collapse = collapse)))
}

db_format_sql_column <- function(x, is_binary) {
  if (is_binary || is.list(x)) {
    return(purrr::map_chr(x, function(value) {
      if (is.null(value) || (length(value) == 1L && is.na(value))) return("NULL")
      if (is_binary) return(db_binary_literal(value))
      db_escape_string_literal(as.character(value))
    }))
  }

  if (inherits(x, "POSIXct")) {
    out <- db_timestamp_literal(x)
  } else if (is.object(x) && !is.factor(x) && !inherits(x, "Date")) {
    # Some classes format differently as a vector (e.g. hms pads fractions).
    out <- purrr::map_chr(x, \(value) if (is.na(value)) NA_character_ else as.character(value))
    if (!is.numeric(x) && !is.logical(x)) return(db_escape_string_literal(out))
  } else if (is.logical(x) || is.numeric(x)) {
    out <- as.character(x)
  } else {
    return(db_escape_string_literal(as.character(x)))
  }
  out[is.na(x)] <- "NULL"
  out
}

# Format raw bytes as a Databricks binary literal.
db_binary_literal <- function(val) {
  if (!is.raw(val)) {
    cli::cli_abort("Binary columns must contain raw vectors or `NULL` values.")
  }

  paste0("X'", paste(toupper(as.character(val)), collapse = ""), "'")
}

db_timestamp_literal <- function(val) {
  # Match Arrow's POSIXct-to-microsecond conversion used by volume writes.
  micros <- trunc(as.numeric(val) * 1e6)
  paste0("TIMESTAMP_MICROS(", sprintf("%.0f", micros), ")")
}

#' Escape string literals for inline SQL VALUES
#' @keywords internal
db_escape_string_literal <- function(val) {
  # Spark SQL accepts backslash-escaped quotes; escape backslashes first
  escaped <- gsub("\\", "\\\\", val, fixed = TRUE)
  escaped <- gsub("'", "\\'", escaped, fixed = TRUE)
  out <- paste0("'", escaped, "'")
  out[is.na(val)] <- "NULL"
  out
}

#' Check if volume method should be used
#' @keywords internal
db_should_use_volume_method <- function(value, staging_volume) {
  if (!is.null(staging_volume) && nzchar(staging_volume)) {
    return(TRUE)
  }

  n_rows <- nrow(value)
  if (n_rows > 50000) {
    cli::cli_abort(c(
      "Cannot write {n_rows} rows without volume staging.",
      "i" = "For more than 50,000 rows, set {.arg staging_volume} to a Unity Catalog volume path."
    ))
  } else if (n_rows >= 20000) {
    cli::cli_warn(c(
      "Writing {n_rows} rows using standard SQL method will be slow.",
      "i" = "Consider setting {.arg staging_volume} to a Unity Catalog volume path."
    ))
  }

  FALSE
}

#' Write table using volume-based approach
#' @param field.types Named character vector of SQL types for columns when
#'   creating or replacing a table. Unspecified columns use [DBI::dbDataType()].
#'   Volume writes without overrides infer types from Parquet. Databricks
#'   validates SQL types and enforces the declared schema, including
#'   `CHAR`/`VARCHAR` length limits. Appends use the existing table schema.
#' @keywords internal
db_write_table_volume <- function(
  conn,
  quoted_name,
  value,
  staging_volume,
  append = FALSE,
  show_progress = TRUE,
  field.types = NULL,
  overwrite = FALSE
) {
  db_assert_show_progress(show_progress)
  has_field_types <- length(field.types) > 0L
  if (!rlang::is_installed("arrow")) {
    cli::cli_abort(c(
      "Volume-based writes require the {.pkg arrow} package.",
      "i" = "Install it with {.code install.packages('arrow')}."
    ))
  }

  # Validate volume path
  staging_volume <- is_valid_volume_path(staging_volume)

  if (
    !db_volume_dir_exists(staging_volume, host = conn@host, token = conn@token)
  ) {
    cli::cli_abort("Staging volume directory does not exist: {.path {staging_volume}}")
  }

  # Unique per process without touching the user's RNG state
  temp_dirname <- paste0(
    "brickster_upload_",
    format(Sys.time(), "%Y%m%d_%H%M%S"),
    "_",
    fs::path_file(fs::file_temp(pattern = ""))
  )

  volume_dataset_path <- fs::path(staging_volume, temp_dirname)
  local_temp_dir <- fs::path(fs::path_temp(), temp_dirname)

  # Set up cleanup hooks to ensure cleanup happens even if there are errors
  on.exit(
    {
      # Cleanup local directory
      if (fs::dir_exists(local_temp_dir)) {
        fs::dir_delete(local_temp_dir)
      }

      # Clean up volume directory (recursive since it contains files)
      # Use tryCatch to avoid errors during cleanup from stopping the exit handler
      if (show_progress) {
        cli::cli_progress_step("Clearing staged files")
      }

      tryCatch(
        {
          db_volume_dir_delete(
            volume_dataset_path,
            recursive = TRUE,
            host = conn@host,
            token = conn@token
          )

          if (show_progress) {
            cli::cli_progress_done()
          }
        },
        error = function(e) {
          # Directory was never created (upload failed early), nothing to clean up
          if (rlang::cnd_inherits(e, "httr2_http_404")) {
            if (show_progress) {
              cli::cli_progress_done()
            }
            return(invisible(NULL))
          }

          if (show_progress) {
            cli::cli_progress_done(result = "failed")
          }

          # Log cleanup failure but don't stop execution
          cli::cli_warn(
            "Failed to clean up volume directory {volume_dataset_path}: {e$message}"
          )
        }
      )
    },
    add = TRUE
  )

  # Convert to Parquet
  if (show_progress) {
    cli::cli_progress_step("Writing files")
  }

  arrow::write_dataset(
    value,
    local_temp_dir,
    format = "parquet",
    compression = "zstd",
    max_rows_per_file = 5000000L
  )

  if (show_progress) {
    cli::cli_progress_done()
  }

  # Upload files to volume (creates the staging directory)
  db_volume_upload_dir(
    local_dir = local_temp_dir,
    volume_dir = volume_dataset_path,
    overwrite = TRUE,
    recursive = TRUE,
    host = conn@host,
    token = conn@token
  )

  # Execute SQL to create/populate table
  if (show_progress) {
    cli::cli_progress_step(
      if (append) {
        "Appending data to table"
      } else {
        "Creating table from uploaded data"
      },
      if (append) "Data appended" else "Table created"
    )
  }

  read_sql <- paste0(
    "SELECT * FROM READ_FILES(", db_escape_string_literal(volume_dataset_path),
    ", format => 'parquet', schemaEvolutionMode => 'none')"
  )
  if (append || has_field_types) {
    db_insert_table_data(conn, quoted_name, value, field.types, read_sql, append, overwrite)
  } else {
    write_sql <- paste0(
      if (overwrite) "CREATE OR REPLACE TABLE " else "CREATE TABLE ",
      quoted_name, " AS ", read_sql
    )
    db_execute_statement(conn, write_sql, "INLINE")
  }

  if (show_progress) cli::cli_progress_done()
}

db_append_table <- function(conn, name, value, ..., row.names = FALSE) {
  if (nrow(value) == 0L) {
    cli::cli_abort("Cannot append empty data frame")
  }
  dbWriteTable(conn, name, value, append = TRUE, row.names = row.names, ...)
}

#' Append rows to an existing Databricks table
#' @param conn A DatabricksConnection object
#' @param name Table name (character, Id, or SQL)
#' @inheritParams dbWriteTable,DatabricksConnection,character,data.frame-method
#' @param ... Additional arguments
#' @param row.names If `TRUE`, preserve row names as a column
#' @returns `TRUE` invisibly on success
#' @family DBI table writes
#' @export
setMethod(
  "dbAppendTable",
  signature = c("DatabricksConnection", "character", "data.frame"),
  db_append_table
)

#' Append rows to an existing Databricks table (Id method)
#' @param conn A DatabricksConnection object
#' @param name Table name as Id object
#' @inheritParams dbWriteTable,DatabricksConnection,character,data.frame-method
#' @param ... Additional arguments
#' @param row.names If `TRUE`, preserve row names as a column
#' @returns `TRUE` invisibly on success
#' @family DBI table writes
#' @export
setMethod(
  "dbAppendTable",
  signature = c("DatabricksConnection", "Id", "data.frame"),
  db_append_table
)

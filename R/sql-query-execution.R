# https://docs.databricks.com/api/workspace/statementexecution
# https://docs.databricks.com/en/sql/admin/sql-execution-tutorial.html#language-curl

#' Execute SQL Query
#'
#' @details Refer to the
#' [web documentation](https://docs.databricks.com/api/workspace/statementexecution/executestatement)
#' for detailed material on interaction of the various parameters and general recommendations
#'
#' @param statement String, the SQL statement to execute. The statement can
#' optionally be parameterized, see `parameters`.
#' @param warehouse_id String, ID of warehouse upon which to execute a statement.
#' @param catalog String, sets default catalog for statement execution, similar
#' to `USE CATALOG` in SQL.
#' @param schema String, sets default schema for statement execution, similar
#' to `USE SCHEMA` in SQL.
#' @param parameters List of Named Lists, parameters to pass into a SQL
#' statement containing parameter markers.
#'
#' A parameter consists of a name, a value, and *optionally* a type.
#' To represent a `NULL` value, the value field may be omitted or set to `NULL`
#' explicitly.
#'
#' See [docs](https://docs.databricks.com/api/workspace/statementexecution/executestatement)
#' for more details.
#' @param query_tags Optional named list of execution-level query tags, for
#'   example `list(team = "informatics", environment = "dev")`. Supply at most
#'   20 tags with unique, non-empty names and single string values. Use a `NULL`
#'   value for a key-only tag. `NULL` or `list()` omits tags from the request.
#'   Tags are recorded in `system.query.history.query_tags`; they are distinct
#'   from the saved-query metadata `tags` in [db_query_create()].
#' @param row_limit Integer, applies the given row limit to the statement's
#' result set, but unlike the `LIMIT` clause in SQL, it also sets the
#' `truncated` field in the response to indicate whether the result was trimmed
#' due to the limit or not.
#' @param byte_limit Integer, applies the given byte limit to the statement's
#' result size. Byte counts are based on internal data representations and
#' might not match the final size in the requested format. If the result was
#' truncated due to the byte limit, then `truncated` in the response is set to
#' true. When using `EXTERNAL_LINKS` disposition, a default byte_limit of
#' 100 GiB is applied if `byte_limit` is not explicitly set.
#' @param disposition One of `"INLINE"` (default) or `"EXTERNAL_LINKS"`. See
#' [docs](https://docs.databricks.com/api/workspace/statementexecution/executestatement)
#' for details.
#' @param format One of `"JSON_ARRAY"` (default), `"ARROW_STREAM"`, or `"CSV"`.
#' See [docs](https://docs.databricks.com/api/workspace/statementexecution/executestatement)
#' for details.
#' @param wait_timeout String, default is `"0s"`. The time in seconds the call
#' will wait for the statement's result set as `Ns`, where `N` can be set to
#' `0` or to a value between `5` and `50`.
#' When set to `0s`, the statement will execute in asynchronous mode and the
#' call will not wait for the execution to finish. In this case, the call
#' returns directly with `PENDING` state and a statement ID which can be used
#' for polling with [db_sql_exec_status()].
#'
#' When set between `5` and `50` seconds, the call will behave synchronously up
#' to this timeout and wait for the statement execution to finish. If the
#' execution finishes within this time, the call returns immediately with a
#' manifest and result data (or a `FAILED` state in case of an execution error).
#'
#' If the statement takes longer to execute, `on_wait_timeout` determines what
#' should happen after the timeout is reached.
#'
#' @param on_wait_timeout One of `"CONTINUE"` (default) or `"CANCEL"`.
#' When `wait_timeout` > `0s`, the call will block up to the specified time.
#' If the statement execution doesn't finish within this time,
#' `on_wait_timeout` determines whether the execution should continue or be
#' canceled.
#'
#' When set to `CONTINUE`, the statement execution continues asynchronously and
#' the call returns a statement ID which can be used for polling with
#' [db_sql_exec_status()].
#'
#' When set to `CANCEL`, the statement execution is canceled and the call
#' returns with a `CANCELED` state.
#' @inheritParams auth_params
#' @inheritParams db_sql_warehouse_create
#'
#' @family SQL Execution APIs
#'
#' @export
#' @returns If `perform_request = TRUE`, the full API response as a list,
#'   including `statement_id`, `status`, and any available `manifest` and
#'   `result`. If `FALSE`, an `httr2_request`.
db_sql_exec_query <- function(
  statement,
  warehouse_id,
  catalog = NULL,
  schema = NULL,
  parameters = NULL,
  row_limit = NULL,
  byte_limit = NULL,
  disposition = c("INLINE", "EXTERNAL_LINKS"),
  format = c("JSON_ARRAY", "ARROW_STREAM", "CSV"),
  wait_timeout = "0s",
  on_wait_timeout = c("CONTINUE", "CANCEL"),
  host = db_host(),
  token = db_token(),
  perform_request = TRUE,
  query_tags = NULL
) {
  query_tags <- db_sql_format_query_tags(query_tags)
  disposition <- match.arg(disposition)
  format <- match.arg(format)
  on_wait_timeout <- match.arg(on_wait_timeout)

  body <- list(
    statement = statement,
    warehouse_id = warehouse_id,
    catalog = catalog,
    schema = schema,
    parameters = parameters,
    query_tags = query_tags,
    row_limit = row_limit,
    byte_limit = byte_limit,
    disposition = disposition,
    format = format,
    wait_timeout = wait_timeout,
    on_wait_timeout = on_wait_timeout
  )

  req <- db_request(
    endpoint = "sql/statements",
    method = "POST",
    version = "2.0",
    body = body,
    host = host,
    token = token
  )

  if (perform_request) {
    db_perform_request(req)
  } else {
    req
  }
}

#' Cancel SQL Query
#'
#' @details
#' Requests that an executing statement be canceled. Callers must poll for
#' status to see the terminal state.
#'
#' [Read more on Databricks API docs](https://docs.databricks.com/api/workspace/statementexecution/cancelexecution)
#'
#' @param statement_id String, query execution `statement_id`
#' @inheritParams auth_params
#' @inheritParams db_sql_warehouse_create
#'
#' @family SQL Execution APIs
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_sql_exec_cancel <- function(
  statement_id,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  req <- db_request(
    endpoint = paste0("sql/statements/", statement_id, "/cancel"),
    method = "POST",
    version = "2.0",
    host = host,
    token = token
  )

  if (perform_request) {
    db_perform_request(req)
  } else {
    req
  }
}


#' Get SQL Query Status
#'
#' @details
#' This request can be used to poll for the statement's status.
#' When the `status.state` field is `SUCCEEDED` it will also return the result
#' manifest and the first chunk of the result data.
#'
#' When the statement is in the terminal states `CANCELED`, `CLOSED` or
#' `FAILED`, it returns HTTP `200` with the state set.
#'
#' After at least 12 hours in terminal state, the statement is removed from the
#' warehouse and further calls will receive an HTTP `404` response.
#'
#' [Read more on Databricks API docs](https://docs.databricks.com/api/workspace/statementexecution/getstatement)
#'
#' @inheritParams auth_params
#' @inheritParams db_sql_exec_cancel
#' @inheritParams db_sql_warehouse_create
#'
#' @family SQL Execution APIs
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_sql_exec_status <- function(
  statement_id,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  req <- db_request(
    endpoint = paste0("sql/statements/", statement_id),
    method = "GET",
    version = "2.0",
    host = host,
    token = token
  )

  if (perform_request) {
    db_perform_request(req)
  } else {
    req
  }
}


#' Get SQL Query Results
#'
#' @details
#' After the statement execution has `SUCCEEDED`, this request can be used to
#' fetch any chunk by index.
#'
#' Whereas the first chunk with chunk_index = `0` is typically fetched with
#' [db_sql_exec_result()] or [db_sql_exec_status()], this request can be used
#' to fetch subsequent chunks
#'
#' The response structure is identical to the nested result element described
#' in the [db_sql_exec_result()] request, and similarly includes the
#' `next_chunk_index` and `next_chunk_internal_link` fields for simple
#' iteration through the result set.
#'
#' [Read more on Databricks API docs](https://docs.databricks.com/api/workspace/statementexecution/getstatementresultchunkn)
#'
#' @param chunk_index Integer, chunk index to fetch result. Starts from `0`.
#' @inheritParams db_sql_exec_cancel
#' @inheritParams auth_params
#' @inheritParams db_sql_warehouse_create
#'
#' @family SQL Execution APIs
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_sql_exec_result <- function(
  statement_id,
  chunk_index,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  req <- db_request(
    endpoint = paste0(
      "sql/statements/",
      statement_id,
      "/result/chunks/",
      chunk_index
    ),
    method = "GET",
    version = "2.0",
    host = host,
    token = token
  )

  if (perform_request) {
    db_perform_request(req)
  } else {
    req
  }
}

db_sql_abort <- function(status) {
  message <- status$error$message
  if (!rlang::is_string(message) || !nzchar(message)) {
    message <- paste("Query failed with status:", status$state %||% "unknown")
  }
  cli::cli_abort(
    "{message}",
    class = "brickster_sql_error",
    sql_state = status$sql_state,
    error_code = status$error$error_code
  )
}

#' Poll a Query Until Successful
#'
#' @inheritParams db_sql_exec_cancel
#' @param interval Maximum seconds between checks. The first delay is at most
#'   0.1 seconds and doubles after each pending response until it reaches this limit.
#' @param show_progress If `TRUE`, show progress updates during polling (default: `TRUE`)
#' @param resp Optional initial response from [db_sql_exec_query()].
#' @param deadline Elapsed time after which to stop requesting status updates.
db_sql_exec_poll_for_success <- function(
  statement_id,
  interval = 1,
  show_progress = TRUE,
  host = db_host(),
  token = db_token(),
  resp = NULL,
  deadline = Inf
) {
  running <- c("RUNNING", "PENDING")
  if (is.null(resp) || (resp$status$state %||% "") %in% running) {
    operation <- paste("SQL statement", statement_id)
    db_poll_wait(deadline, 0, operation, resp$status$state %||% "unknown")
    delay <- min(interval, 0.1)
    if (show_progress) {
      cli::cli_progress_step("Executing query")
    }
    repeat {
      resp <- db_sql_exec_status(statement_id = statement_id, host = host, token = token)
      if (!(resp$status$state %||% "") %in% running) break
      db_poll_wait(deadline, delay, operation, resp$status$state)
      delay <- min(2 * delay, interval)
    }
  }

  if (!identical(resp$status$state, "SUCCEEDED")) {
    db_sql_abort(resp$status)
  }

  resp
}


# Internal Helper Functions for SQL Execution -------------------------------

db_sql_format_query_tags <- function(query_tags) {
  if (is.null(query_tags)) {
    return(NULL)
  }
  if (!rlang::is_bare_list(query_tags)) {
    cli::cli_abort("{.arg query_tags} must be a named list, for example {.code list(team = 'informatics')}.")
  }
  if (length(query_tags) == 0L) {
    return(NULL)
  }

  keys <- names(query_tags)
  if (is.null(keys) || anyNA(keys) || any(!nzchar(trimws(keys)))) {
    cli::cli_abort("Every tag in {.arg query_tags} must have a non-empty name.")
  }
  if (anyDuplicated(keys)) {
    cli::cli_abort("Tag names in {.arg query_tags} must be unique.")
  }
  if (length(query_tags) > 20L) {
    cli::cli_abort("{.arg query_tags} must contain at most 20 tags; remove extra tags to avoid server-side truncation.")
  }

  unname(purrr::imap(query_tags, function(value, key) {
    if (is.null(value)) {
      return(list(key = key))
    }
    if (!is.character(value) || length(value) != 1L || is.na(value)) {
      cli::cli_abort("Tag {.val {key}} in {.arg query_tags} must be a single non-missing string or {.code NULL} for a key-only tag.")
    }
    list(key = key, value = unname(value))
  }))
}

#' Execute SQL Query and Wait for Completion
#'
#' @description
#' Internal helper that executes a query and waits for completion.
#' This separates the execution/polling logic from result fetching.
#'
#' @inheritParams db_sql_exec_query
#' @inheritParams db_sql_query
#' @param wait_timeout Initial wait timeout (default "0s")
#' @returns Status response with manifest when query completes successfully
#' @keywords internal
db_sql_exec_and_wait <- function(
  warehouse_id,
  statement,
  catalog = NULL,
  schema = NULL,
  parameters = NULL,
  row_limit = NULL,
  byte_limit = NULL,
  wait_timeout = "0s",
  disposition = c("EXTERNAL_LINKS", "INLINE"),
  format = c("ARROW_STREAM", "JSON_ARRAY"),
  host = db_host(),
  token = db_token(),
  show_progress = TRUE,
  query_tags = NULL,
  poll_timeout = Inf
) {
  deadline <- db_poll_deadline(poll_timeout, 0.1)
  disposition <- match.arg(disposition)
  format <- match.arg(format)

  # Execute query with optional progress tracking
  if (show_progress) {
    cli::cli_progress_step("Submitting query")
  }

  resp <- db_sql_exec_query(
    warehouse_id = warehouse_id,
    statement = statement,
    disposition = disposition,
    format = format,
    wait_timeout = wait_timeout,
    on_wait_timeout = "CONTINUE",
    catalog = catalog,
    schema = schema,
    parameters = parameters,
    query_tags = query_tags,
    row_limit = row_limit,
    byte_limit = byte_limit,
    host = host,
    token = token
  )

  db_sql_exec_poll_for_success(
    resp$statement_id, interval = 0.1, show_progress = show_progress,
    host = host, token = token, resp = resp, deadline = deadline
  )
}

#' Create Empty R Vector from Databricks SQL Type
#'
#' @description
#' Internal helper that maps Databricks SQL types to appropriate empty R vectors.
#' Used for creating properly typed empty tibbles from schema information.
#'
#' @param sql_type Character string representing Databricks SQL type
#' @returns Empty R vector of appropriate type
#' @keywords internal
db_sql_type_to_empty_vector <- function(sql_type) {
  sql_type <- toupper(sql_type)

  if (sql_type %in% c("BYTE", "SHORT", "INT", "LONG")) {
    integer(0)
  } else if (sql_type %in% c("FLOAT", "DOUBLE", "DECIMAL")) {
    numeric(0)
  } else if (sql_type %in% c("BOOLEAN")) {
    logical(0)
  } else if (sql_type %in% c("DATE")) {
    as.Date(character(0))
  } else if (sql_type %in% c("TIMESTAMP", "TIMESTAMP_NTZ")) {
    as.POSIXct(character())
  } else if (sql_type %in% c("BINARY", "ARRAY", "MAP")) {
    # Arrow's list subclasses cannot bind to an untyped list(). Let the
    # first non-empty chunk determine the exact element type.
    vctrs::unspecified(0L)
  } else if (sql_type == "STRUCT") {
    tibble::tibble()
  } else {
    character(0)
  }
}

#' Process Inline SQL Query Results
#'
#' @description
#' Internal helper that processes inline JSON_ARRAY results from a completed query.
#' Used for metadata queries and small result sets.
#'
#' @param rows Rows from the inline query response
#' @param manifest Query result manifest containing schema information
#' @returns tibble with query results
#' @keywords internal
db_sql_process_inline <- function(rows, manifest) {
  # JSON_ARRAY carries text or null. Keep exact decimals and large integers
  # as supplied, even when an entire page is missing.
  columns <- purrr::list_transpose(rows, default = NA_character_)
  names(columns) <- purrr::map_chr(manifest$schema$columns, "name")
  tibble::as_tibble(columns)
}

#' Read one INLINE result chunk
#'
#' @inheritParams db_sql_fetch_results
#' @param index Zero-based chunk index.
#' @returns A list of rows containing text or SQL nulls.
#' @keywords internal
db_sql_fetch_inline <- function(resp, index, fetch_timeout, host, token) {
  # Chunk zero arrives with the status response.
  if (index == 0L) return(resp$result$data_array %||% list())
  req <- db_sql_exec_result(
    statement_id = resp$statement_id,
    chunk_index = index,
    host = host,
    token = token,
    perform_request = FALSE
  )
  if (!is.null(fetch_timeout)) {
    req <- httr2::req_timeout(req, fetch_timeout)
  }
  db_perform_request(req)$data_array %||% list()
}

#' Create Empty Data Frame from Query Manifest
#'
#' @description
#' Helper function that creates an empty data frame with proper column types
#' based on the query result manifest schema. Used when query returns zero rows.
#'
#' @param manifest Query result manifest containing schema information
#' @returns tibble with zero rows but correct column types
#' @keywords internal
db_sql_create_empty_result <- function(manifest) {
  columns <- manifest$schema$columns
  empty <- if (identical(manifest$format, "JSON_ARRAY")) {
    purrr::map(columns, \(col) character())
  } else {
    purrr::map(columns, \(col) db_sql_type_to_empty_vector(col$type_name))
  }
  names(empty) <- purrr::map_chr(columns, "name")
  tibble::as_tibble(empty)
}

#' Fetch SQL Query Results from Completed Query
#'
#' @description
#' Internal helper that fetches and processes results from a completed query.
#' Handles empty results, INLINE JSON arrays, and EXTERNAL_LINKS Arrow streams.
#'
#' @param resp Query status response from SQL execution
#' @param return_arrow Boolean, return arrow Table instead of tibble
#' @param max_active_connections Integer for concurrent downloads
#' @param fetch_timeout Integer, timeout in seconds for downloading each result chunk
#' @param row_limit Maximum number of rows to return.
#' @param cursor Optional per-result DBI environment holding unread rows.
#' @param host Databricks host
#' @param token Databricks token
#' @param show_progress If `TRUE`, show progress updates during result fetching (default: `TRUE`)
#' @returns A tibble for INLINE or empty results. For non-empty EXTERNAL_LINKS
#'   results, a tibble or an Arrow Table according to `return_arrow` and whether
#'   the arrow package is installed.
#' @keywords internal
db_sql_fetch_results <- function(
  resp,
  return_arrow = FALSE,
  max_active_connections = 30,
  fetch_timeout = 300,
  row_limit = NULL,
  host = db_host(),
  token = db_token(),
  show_progress = TRUE,
  cursor = NULL
) {
  manifest <- resp$manifest
  if (!is.null(resp$result$data_array)) manifest$format <- "JSON_ARRAY"
  inline <- identical(manifest$format, "JSON_ARRAY")
  offset <- cursor$rows_fetched %||% 0
  n <- min(manifest$total_row_count - offset, row_limit %||% Inf)
  if (n == 0) return(db_sql_create_empty_result(manifest))

  # Read the buffer first. Slice only the requested rows on small fetches.
  slice <- function(rows, i) if (inline) rows[i] else rows[i, ]
  buffer <- cursor$buffer
  if (!is.null(buffer)) {
    pos <- cursor$position %||% 0L
    available <- NROW(buffer) - pos
    buffer <- slice(buffer, pos + seq_len(min(n, available)))
    if (n <= available) {
      out <- if (inline) db_sql_process_inline(buffer, manifest) else buffer
      cursor$position <- pos + n
      if (n == available) cursor$buffer <- NULL
      return(out)
    }
  }

  if (!inline && show_progress) cli::cli_progress_step("Fetching {cli::no(n)} rows")
  first <- cursor$next_chunk %||% 0L
  batches <- db_sql_chunk_batches(manifest, first, offset + n)
  parts <- if (is.null(buffer)) list() else list(buffer)
  chunks <- purrr::reduce(batches, function(acc, indices) {
    if (acc$count >= n) return(rlang::done(acc))
    if (inline) {
      rows <- db_sql_fetch_inline(resp, indices, fetch_timeout, host, token)
    } else {
      data <- db_sql_fetch_external(
        resp, indices, max_active_connections, fetch_timeout,
        host, token, show_progress
      )
      rows <- db_sql_read_chunks(data, return_arrow)
    }
    acc$parts[[length(acc$parts) + 1L]] <- rows
    acc$count <- acc$count + NROW(rows)
    acc$next_chunk <- acc$next_chunk + length(indices)
    acc$last_size <- length(indices)
    acc
  }, .init = list(parts = parts, count = NROW(buffer), next_chunk = first))

  if (chunks$count < n) {
    mode <- if (inline) "INLINE" else "external"
    cli::cli_abort("Received {chunks$count} {mode} result rows, but expected {n}. Retry the query.")
  }

  parts <- chunks$parts
  buffer <- NULL
  position <- 0L
  if (chunks$count > n) {
    last <- length(parts)
    rows <- parts[[last]]
    used <- NROW(rows) - (chunks$count - n)
    parts[[last]] <- slice(rows, seq_len(used))
    if (!is.null(cursor)) {
      if (chunks$last_size == 1L) {
        buffer <- rows
        position <- used
      } else {
        # Keep only the unread tail of a parallel download.
        buffer <- slice(rows, seq.int(used + 1, NROW(rows)))
      }
    }
  }
  out <- if (inline) {
    rows <- if (length(parts) == 1L) parts[[1L]] else purrr::list_flatten(parts)
    db_sql_process_inline(rows, manifest)
  } else {
    db_sql_bind_chunks(parts)
  }

  # Advance the cursor only after download and conversion have succeeded.
  if (!is.null(cursor)) {
    cursor$next_chunk <- chunks$next_chunk
    cursor$response$manifest <- manifest
    cursor$response$result <- NULL
    cursor$buffer <- buffer
    cursor$position <- position
  }
  out
}

db_sql_chunk_batches <- function(manifest, first, end) {
  count <- manifest$total_chunk_count %||% 1L
  if (first >= count) return(list())
  indices <- seq.int(first, count - 1L)
  # An integer sequence gives reduce() one chunk at a time. Only external
  # results support parallel batches, passed as a list of index vectors.
  if (identical(manifest$format, "JSON_ARRAY")) return(indices)
  if (end >= manifest$total_row_count || length(indices) == 1L) return(list(indices))
  if (length(manifest$chunks) != count) return(indices)

  # Stop at the first chunk outside this page. Fall back to one at a time
  # if an offset is missing.
  offset <- function(i) manifest$chunks[[i + 1L]]$row_offset
  boundary <- purrr::detect(indices, function(i) !isTRUE(offset(i) < end))
  if (is.null(boundary)) return(list(indices))
  if (boundary == first || !isTRUE(offset(boundary) >= end)) return(indices)
  list(seq.int(first, boundary - 1L))
}

db_sql_bind_chunks <- function(chunks) {
  if (length(chunks) == 1L) return(chunks[[1L]])
  if (inherits(chunks[[1L]], "Table")) return(do.call(arrow::concat_tables, chunks))
  purrr::list_rbind(chunks)
}

db_sql_download_request <- function(link, fetch_timeout) {
  req <- httr2::request(link) |>
    httr2::req_retry(max_tries = 3, backoff = ~1, retry_on_failure = TRUE)
  if (!is.null(fetch_timeout)) {
    req <- httr2::req_timeout(req, fetch_timeout)
  }
  req
}

#' Download External SQL Result Chunks
#'
#' @keywords internal
db_sql_fetch_external <- function(
  resp,
  indices,
  max_active_connections,
  fetch_timeout,
  host,
  token,
  show_progress
) {
  first_link <- if (indices[[1]] == 0L) {
    # dbColumnInfo() can cache this link well before the first dbFetch().
    link <- purrr::pluck(resp, "result", "external_links", 1L)
    expires <- link$expiration
    if (is.null(expires) ||
        !isTRUE(as.POSIXct(expires, format = "%Y-%m-%dT%H:%M:%OSZ", tz = "UTC") <= Sys.time())) {
      link$external_link
    }
  }
  if (length(indices) == 1L) {
    if (is.null(first_link)) {
      chunk <- db_sql_exec_result(resp$statement_id, indices[[1]], host = host, token = token)
      first_link <- chunk$external_links[[1]]$external_link
    }
    req <- db_sql_download_request(first_link, fetch_timeout)
    return(list(httr2::req_perform(req)))
  }
  if (!is.null(first_link)) indices <- indices[-1L]
  reqs <- purrr::map(
    indices, db_sql_exec_result, statement_id = resp$statement_id,
    host = host, token = token, perform_request = FALSE
  )
  links <- httr2::req_perform_parallel(reqs, max_active = 3, progress = FALSE) |>
    purrr::map(httr2::resp_body_json) |>
    purrr::map_chr(\(x) x$external_links[[1]]$external_link)
  requests <- purrr::map(c(first_link, links), db_sql_download_request, fetch_timeout = fetch_timeout)

  httr2::req_perform_parallel(
    requests,
    max_active = max_active_connections,
    progress = if (show_progress) {
      list(
        clear = TRUE,
        format = "Downloading {cli::pb_bar} {cli::pb_percent} [{cli::pb_elapsed}]",
        format_failed = "Download failed [{cli::pb_elapsed}]",
        type = "iterator"
      )
    } else {
      FALSE
    }
  )
}

db_sql_read_chunks <- function(data, return_arrow) {
  if (rlang::is_installed("arrow")) {
    tables <- purrr::map(data, \(x) arrow::read_ipc_stream(x$body, as_data_frame = FALSE))
    results <- db_sql_bind_chunks(tables)
    if (return_arrow) results else tibble::as_tibble(results)
  } else {
    purrr::map(data, \(x) tibble::as_tibble(nanoarrow::read_nanoarrow(x$body))) |>
      db_sql_bind_chunks()
  }
}

db_assert_row_limit <- function(row_limit) {
  if (!is.null(row_limit) && (!is.numeric(row_limit) || length(row_limit) != 1L ||
      !is.finite(row_limit) || row_limit < 0 || row_limit != trunc(row_limit))) {
    cli::cli_abort("{.arg row_limit} must be a non-negative whole number or NULL.")
  }
}

#' Execute query with SQL Warehouse
#'
#' @inheritParams db_sql_exec_query
#' @param return_arrow Boolean, determine if result is [tibble::tibble] or
#' [arrow::Table].
#' @param max_active_connections Integer to decide on concurrent downloads.
#' @param fetch_timeout Integer, timeout in seconds for downloading each result chunk
#' @param disposition Disposition mode ("INLINE" or "EXTERNAL_LINKS").
#'   INLINE results are fetched across all chunks up to `row_limit` and returned
#'   as a tibble with character columns and `NA_character_` for SQL nulls.
#'   Use `EXTERNAL_LINKS` for Arrow's native data types.
#' @param wait_timeout Initial wait timeout, default `"5s"`. See [db_sql_exec_query()].
#' @param poll_timeout Positive number of seconds to wait for SQL execution,
#'   measured from the start of this call. The default (`Inf`) waits indefinitely.
#'   The limit is checked between requests. A request in progress can finish
#'   later. Timing out stops local polling and leaves the statement running.
#'   Check the statement ID with [db_sql_exec_status()] before resubmitting.
#' @param show_progress If `TRUE`, show progress updates during query execution (default: `TRUE`)
#' @returns [tibble::tibble] or [arrow::Table].
#' @family SQL Execution APIs
#' @export
db_sql_query <- function(
  warehouse_id,
  statement,
  schema = NULL,
  catalog = NULL,
  parameters = NULL,
  row_limit = NULL,
  byte_limit = NULL,
  wait_timeout = "5s",
  return_arrow = FALSE,
  max_active_connections = 30,
  fetch_timeout = 300,
  disposition = "EXTERNAL_LINKS",
  host = db_host(),
  token = db_token(),
  show_progress = TRUE,
  query_tags = NULL,
  poll_timeout = Inf
) {
  disposition <- match.arg(disposition, c("EXTERNAL_LINKS", "INLINE"))
  db_assert_row_limit(row_limit)
  format <- if (disposition == "INLINE") "JSON_ARRAY" else "ARROW_STREAM"

  # Execute query and wait for completion
  resp <- db_sql_exec_and_wait(
    warehouse_id = warehouse_id,
    statement = statement,
    catalog = catalog,
    schema = schema,
    parameters = parameters,
    query_tags = query_tags,
    row_limit = if (!is.null(row_limit)) max(1, row_limit),
    byte_limit = byte_limit,
    wait_timeout = wait_timeout,
    poll_timeout = poll_timeout,
    disposition = disposition,
    format = format,
    host = host,
    token = token,
    show_progress = show_progress
  )

  db_sql_fetch_results(
    resp = resp,
    return_arrow = return_arrow,
    max_active_connections = max_active_connections,
    fetch_timeout = fetch_timeout,
    row_limit = row_limit,
    host = host,
    token = token,
    show_progress = show_progress
  )
}

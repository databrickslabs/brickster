#' Create an Execution Context
#'
#' @param cluster_id The ID of the cluster to create the context for.
#' @param language The language for the context. One of `python`, `sql`, `scala`,
#' `r`.
#' @inheritParams auth_params
#' @inheritParams db_sql_warehouse_create
#'
#' @family Execution Context API
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_context_create <- function(
  cluster_id,
  language = c("python", "sql", "scala", "r"),
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  language <- match.arg(language)

  body <- list(
    clusterId = cluster_id,
    language = language
  )

  req <- db_request(
    endpoint = "contexts/create",
    method = "POST",
    version = "1.2",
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

#' Delete an Execution Context
#'
#' @param context_id The ID of the execution context.
#' @inheritParams auth_params
#' @inheritParams db_context_create
#' @inheritParams db_sql_warehouse_create
#'
#' @family Execution Context API
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_context_destroy <- function(
  cluster_id,
  context_id,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  body <- list(
    clusterId = cluster_id,
    contextId = context_id
  )

  req <- db_request(
    endpoint = "contexts/destroy",
    method = "POST",
    version = "1.2",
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

#' Get Information About an Execution Context
#'
#' @inheritParams auth_params
#' @inheritParams db_context_destroy
#' @inheritParams db_sql_warehouse_create
#'
#' @family Execution Context API
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_context_status <- function(
  cluster_id,
  context_id,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  req <- db_request(
    endpoint = "contexts/status",
    method = "GET",
    version = "1.2",
    host = host,
    token = token
  )

  req <- req |>
    httr2::req_url_query(
      clusterId = cluster_id,
      contextId = context_id
    )

  if (perform_request) {
    db_perform_request(req)
  } else {
    req
  }
}

#' Run a Command
#'
#' @param command The command string to run.
#' @param command_file The path to a file containing the command to run.
#' @param options Named list of values used downstream. For example, a
#' 'displayRowLimit' override (used in testing).
#' @inheritParams auth_params
#' @inheritParams db_context_destroy
#' @inheritParams db_context_create
#' @inheritParams db_sql_warehouse_create
#'
#' @family Execution Context API
#'
#' @export
#' @returns With `perform_request = TRUE`, a list with the command `id`
#'   and resolved `language`. With `FALSE`, an `httr2_request`.
db_context_command_run <- function(
  cluster_id,
  context_id,
  language = c("python", "sql", "scala", "r"),
  command = NULL,
  command_file = NULL,
  options = list(),
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  language <- match.arg(language)

  if (is.null(command) == is.null(command_file)) {
    cli::cli_abort(
      "Specify exactly one of {.arg command} or {.arg command_file}."
    )
  }

  if (!is.null(command_file)) {
    command <- curl::form_file(command_file)
  }

  req <- db_request(
    endpoint = "commands/execute",
    method = "POST",
    version = "1.2",
    body = NULL,
    host = host,
    token = token
  )

  req <- httr2::req_body_multipart(
    req,
    clusterId = cluster_id,
    contextId = context_id,
    language = language,
    command = command,
    options = options
  )

  if (perform_request) {
    res <- db_perform_request(req)
    list(id = res$id, language = language)
  } else {
    req
  }
}

#' Run a Command and Wait For Results
#'
#' @param parse_result Boolean, determines if results are parsed automatically.
#' @param poll_timeout Maximum number of seconds to spend waiting for the
#'   command, including submission time. Defaults to `Inf`. The limit is checked
#'   between requests. A timeout stops polling and leaves the command running.
#'   Check its ID with [db_context_command_status()].
#' @inheritParams db_context_command_run
#'
#' @family Execution Context API
#'
#' @export
#' @returns When `parse_result = FALSE`, the final command status as a list.
#'   Otherwise the command text, a rendered image, or `NULL` after displaying
#'   a table, HTML, or an error message.
db_context_command_run_and_wait <- function(
  cluster_id,
  context_id,
  language = c("python", "sql", "scala", "r"),
  command = NULL,
  command_file = NULL,
  options = list(),
  parse_result = TRUE,
  host = db_host(),
  token = db_token(),
  poll_timeout = Inf
) {
  deadline <- db_poll_deadline(poll_timeout, 0.5)
  if (!rlang::is_bool(parse_result)) {
    cli::cli_abort("{.arg parse_result} must be TRUE or FALSE.")
  }

  command <- db_context_command_run(
    cluster_id = cluster_id,
    context_id = context_id,
    language = language,
    command = command,
    command_file = command_file,
    options = options,
    host = host,
    token = token
  )

  operation <- paste("command", command$id)
  db_poll_wait(deadline, 0, operation, "submitted")
  repeat {
    command_status <- db_context_command_status(
      cluster_id = cluster_id,
      context_id = context_id,
      command_id = command$id,
      host = host,
      token = token
    )
    status <- tolower(command_status$status %||% "unknown")
    if (!status %in% c("running", "queued", "cancelling")) break
    db_poll_wait(deadline, 0.5, operation, status)
  }

  if (!parse_result) {
    return(command_status)
  }
  if (status %in% c("cancelled", "canceled")) {
    cli::cli_abort("Command was cancelled. Run it again to get results.")
  }
  if (is.null(command_status$results$resultType)) {
    cli::cli_abort(c(
      "Command ended with status {.val {status}} and no results.",
      "i" = "Check the cluster and execution context."
    ))
  }
  db_context_command_parse(command_status, language = command$language)
}

#' Get Information About a Command
#'
#' @param command_id The ID of the command to get information about.
#' @inheritParams auth_params
#' @inheritParams db_context_status
#' @inheritParams db_sql_warehouse_create
#'
#' @family Execution Context API
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_context_command_status <- function(
  cluster_id,
  context_id,
  command_id,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  req <- db_request(
    endpoint = "commands/status",
    method = "GET",
    version = "1.2",
    host = host,
    token = token
  )

  req <- req |>
    httr2::req_url_query(
      clusterId = cluster_id,
      contextId = context_id,
      commandId = command_id
    )

  if (perform_request) {
    db_perform_request(req)
  } else {
    req
  }
}

#' Cancel a Command
#'
#' @inheritParams auth_params
#' @inheritParams db_context_command_status
#' @inheritParams db_sql_warehouse_create
#'
#' @family Execution Context API
#'
#' @export
#' @returns If `perform_request = TRUE`, returns endpoint-specific API output. If `FALSE`, returns an `httr2_request`.
db_context_command_cancel <- function(
  cluster_id,
  context_id,
  command_id,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
) {
  body <- list(
    clusterId = cluster_id,
    contextId = context_id,
    commandId = command_id
  )

  req <- db_request(
    endpoint = "commands/cancel",
    method = "POST",
    version = "1.2",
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

#' Parse Command Results
#'
#' @param x command output from `db_context_command_status` or
#' `db_context_manager`'s `cmd_run`
#' @inheritParams db_context_create
#'
#' @family Execution Context API
#'
#' @returns command results
#' @keywords internal
db_context_command_parse <- function(
  x,
  language = c("r", "python", "scala", "sql")
) {
  language <- match.arg(language)

  if (x$results$resultType == "error") {
    cli::cli_alert_danger("{handle_cmd_error(x, language)}")
    return(NULL)
  }

  if (x$results$resultType == "table") {
    rlang::check_installed("huxtable", reason = "to display command tables")
    schema <- dplyr::bind_rows(x$results$schema)

    tbl <- purrr::list_transpose(x$results$data) |>
      as.data.frame()

    names(tbl) <- schema$names

    output_tbl <- huxtable::hux(tbl) |>
      huxtable::set_all_borders() |>
      huxtable::set_font_size(10) |>
      huxtable::set_position("left")
    huxtable::print_screen(output_tbl)
    return(NULL)
  }

  # when result is an image save and present
  if (x$results$resultType %in% c("images", "image")) {
    rlang::check_installed(c("magick", "grid"), reason = "to display command images")
    img <- x$results[["fileName"]] %||% x$results$fileNames[[1]]
    # read as raw
    raw <- base64enc::base64decode(what = substr(img, 23, nchar(img)))
    img <- magick::image_read(raw)
    grid::grid.newpage()
    return(grid::grid.raster(img))
  }

  out <- x$results$data
  if (rlang::is_string(out) && grepl("<html|<div", out)) {
    rlang::check_installed("htmltools", reason = "to display command HTML")
    htmltools::html_print(htmltools::HTML(out))
    out <- NULL
  }

  out
}

handle_cmd_error <- function(x, language) {
  if (language %in% c("sql", "scala") && !is.null(x$results$summary)) {
    return(trimws(x$results$summary))
  }
  cause <- x$results$cause %||% x$results$summary %||% "Command failed without an error message."
  if (language == "r" && startsWith(cause, "DATABRICKS_CURRENT_TEMP_CMD__")) {
    cause <- substring(cause, 62)
  }
  trimws(cause)
}

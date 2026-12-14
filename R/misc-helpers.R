#' Get Current User Info
#'
#' @inheritParams auth_params
#' @inheritParams db_sql_warehouse_create
#'
#' @family Databricks Authentication Helpers
#' @returns A list of user metadata if `perform_request = TRUE`, otherwise
#'   an `httr2_request`.
#' @export
db_current_user <- function(host = db_host(), token = db_token(),
                            perform_request = TRUE) {
  req <- db_request(
    endpoint = "preview/scim/v2/Me",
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

#' Detect Current Workspace ID
#'
#' @inheritParams auth_params
#' @inheritParams db_current_user
#'
#' @family Databricks Authentication Helpers
#' @returns If `perform_request = TRUE`, the workspace ID as a string or
#'   `NULL` if the response omits the header. Otherwise an `httr2_request`.
#' @export
db_current_workspace_id <- function(host = db_host(), token = db_token(),
                                    perform_request = TRUE) {

  req <- db_current_user(host = host, token = token, perform_request = FALSE)

  if (perform_request) {
    httr2::resp_header(db_perform_response(req), "x-databricks-org-id")
  } else {
    req
  }
}

#' Detect the Current Workspace's Cloud
#'
#' @inheritParams auth_params
#' @inheritParams db_cluster_list_node_types
#'
#' @family Databricks Authentication Helpers
#' @returns If `perform_request = TRUE`, one of `"aws"`, `"gcp"` or `"azure"`.
#'   Otherwise an `httr2_request` for the node types used to detect the cloud.
#' @export
db_current_cloud <- function(host = db_host(), token = db_token(),
                             perform_request = TRUE) {
  nodes <- db_cluster_list_node_types(
    host = host, token = token, perform_request = perform_request
  )
  if (!perform_request) {
    return(nodes)
  }

  node <- purrr::detect(nodes$node_types, function(x) {
    family <- x$node_instance_type$instance_family
    rlang::is_string(family) && nzchar(trimws(family))
  })
  if (is.null(node)) {
    cli::cli_abort(c(
      "Cannot detect the cloud.",
      "i" = "Check that {.fn db_cluster_list_node_types} returns a node with an instance family."
    ))
  }
  family <- trimws(node$node_instance_type$instance_family)
  switch(sub(" .*", "", family), EC2 = "aws", GCP = "gcp", "azure")
}

# Measure elapsed time so changes to the system clock do not extend a wait.
db_poll_time <- function() proc.time()[["elapsed"]]

db_poll_deadline <- function(poll_timeout, polling_interval) {
  if (!is.numeric(poll_timeout) || length(poll_timeout) != 1L ||
      is.na(poll_timeout) || poll_timeout <= 0) {
    cli::cli_abort("{.arg poll_timeout} must be a positive number of seconds or Inf.")
  }
  if (!is.numeric(polling_interval) || length(polling_interval) != 1L ||
      !is.finite(polling_interval) || polling_interval < 0) {
    cli::cli_abort("{.arg polling_interval} must be a finite, non-negative number of seconds.")
  }
  db_poll_time() + poll_timeout
}

db_poll_wait <- function(deadline, interval, operation, state) {
  remaining <- deadline - db_poll_time()
  if (remaining > 0 && interval > 0) {
    Sys.sleep(min(interval, remaining))
  }
  if (db_poll_time() >= deadline) {
    cli::cli_abort(c(
      "Timed out waiting for {operation}. Last state was {.val {state}}.",
      "i" = "Check its status or increase {.arg poll_timeout}. The operation may still be running."
    ))
  }
}

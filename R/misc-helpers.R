#' Get Current User Info
#'
#' @inheritParams auth_params
#' @inheritParams db_dbfs_create
#'
#' @returns list of user metadata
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
#' @inheritParams db_dbfs_create
#'
#' @returns String
#' @export
db_current_workspace_id <- function(host = db_host(), token = db_token(),
                                    perform_request = TRUE) {

  req <- db_request(
    endpoint = "preview/scim/v2/Me",
    method = "GET",
    version = "2.0",
    host = host,
    token = token
  )

  if (perform_request) {
    resp <- db_perform_response(req) |>
      httr2::resp_headers()

    # workspace id can be extracted from response headers
    resp[["x-databricks-org-id"]]

  } else {
    req
  }
}

#' Detect Current Workspaces Cloud
#'
#' @inheritParams auth_params
#' @inheritParams db_dbfs_create
#'
#' @returns String
#' @export
db_current_cloud <- function(host = db_host(), token = db_token(),
                                    perform_request = TRUE) {

  nodes <- db_cluster_list_node_types(host = host, token = token)
  family <- nodes[[1]][[1]]$node_instance_type$instance_family
  family_prefix <- strsplit(family, " ", fixed = TRUE)[[1]][1]

  if (family_prefix == "EC2") {
    return("aws")
  } else if (family_prefix == "GCP") {
    return("gcp")
  } else {
    return("azure")
  }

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

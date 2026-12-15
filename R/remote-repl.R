lang <- function(x = c("r", "python", "py", "scala", "sql", "sh")) {
  x <- match.arg(x)
  if (x == "r") "R" else x
}

#' Databricks Execution Context Manager (R6 Class)
#'
#' Use `db_context_manager$new()` to create an execution context and
#' `$cmd_run()` to run commands on a Databricks cluster.
#'
#' @family Execution Context API
#' @importFrom R6 R6Class
#' @export
db_context_manager <- R6Class(
  classname = "databricks_context_manager",
  private = list(
    cluster_id = NULL,
    context_id = NULL,
    language = NULL,
    host = NULL,
    token = NULL
  ),

  public = list(
    #' @description Create a new context manager object.
    #' @param cluster_id The ID of the cluster to execute command on.
    #' @param language One of `r`, `python` (or `py`), `scala`, `sql`, or `sh`.
    #' @param host Databricks workspace URL, defaults to calling [db_host()].
    #' @param token Databricks workspace token, defaults to calling [db_token()].
    #' @returns A new `databricks_context_manager` object.
    initialize = function(
      cluster_id,
      language = c("r", "python", "py", "scala", "sql", "sh"),
      host = db_host(),
      token = db_token()
    ) {
      language <- match.arg(language)
      private$language <- language
      private$cluster_id <- cluster_id
      private$host <- host
      private$token <- token
      cluster <- get_and_start_cluster(
        private$cluster_id,
        host = host,
        token = token
      )
      if (!identical(cluster$state, "RUNNING")) {
        cli::cli_abort("Cluster {.val {cluster_id}} is {.val {cluster$state}}. Wait for it to start before creating an execution context.")
      }
      cli::cli_progress_step(
        msg = "{.header Creating execution context...}",
        msg_done = "{.header Execution context created}"
      )
      ctx <- db_context_create(
        cluster_id = private$cluster_id,
        language = if (language %in% c("py", "sh")) "python" else language,
        host = host,
        token = token
      )
      private$context_id <- ctx$id
      cli::cli_progress_done()
    },

    #' @description Destroy the execution context
    #' @returns The response from [db_context_destroy()].
    close = function() {
      db_context_destroy(
        context_id = private$context_id,
        cluster_id = private$cluster_id,
        host = private$host,
        token = private$token
      )
    },

    #' @description Execute a command against a Databricks cluster
    #' @param cmd code to execute against Databricks cluster
    #' @param language Defaults to the language used when creating the manager.
    #' @returns Command results
    cmd_run = function(cmd, language = c("r", "python", "py", "scala", "sql", "sh")) {
      language <- if (missing(language)) private$language else match.arg(language)
      cmd <- paste(cmd, collapse = "\n")

      if (language == "sh") {
        cmd <- paste0("%%sh\n", cmd)
      }
      if (language %in% c("py", "sh")) language <- "python"

      db_context_command_run_and_wait(
        cluster_id = private$cluster_id,
        context_id = private$context_id,
        language = language,
        command = cmd,
        host = private$host,
        token = private$token,
        parse_result = TRUE
      )
    }
  )
)

repl_prompt <- function(language) {
  glue::glue("[Databricks][{lang(language)}]> ")
}

#' Remote REPL to Databricks Cluster
#'
#' @details
#' `db_repl()` will take over the existing console and allow execution of
#' commands against a Databricks cluster. Before connecting, it checks that
#' huxtable (tables), magick and grid (images), and htmltools (HTML) can load.
#'
#' @param cluster_id Cluster ID for the execution context.
#' @param language One of `r`, `python` (or `py`), `scala`, `sql`, or `sh`.
#' @inheritParams auth_params
#'
#' @family Execution Context API
#' @export
#' @returns Invisibly returns `NULL`.
db_repl <- function(
  cluster_id,
  language = c("r", "python", "py", "scala", "sql", "sh"),
  host = db_host(),
  token = db_token()
) {
  if (!rlang::is_interactive()) {
    cli::cli_abort("{.fn db_repl} can only be called in an interactive context")
  }

  language <- match.arg(language)
  packages <- c("huxtable", "magick", "grid", "htmltools")
  unavailable <- purrr::discard(packages, requireNamespace, quietly = TRUE)
  if (length(unavailable)) {
    cli::cli_abort(c(
      "Cannot start the REPL because {.pkg {unavailable}} could not be loaded.",
      "i" = "Install or repair the listed packages before running {.fn db_repl}."
    ))
  }

  manager <- db_context_manager$new(
    cluster_id,
    language,
    host = host,
    token = token
  )
  on.exit(manager$close())

  # prompts for current language
  prompt_main <- repl_prompt(language)
  prompt_cont <- sub("([> ]+)$", "+ ", prompt_main)
  buffer <- character()

  repeat {
    # choose prompt based on R-buffer state
    prompt <- if (language == "r" && length(buffer) > 0) {
      prompt_cont
    } else {
      prompt_main
    }
    line <- readline(prompt)

    # language-switch command always applies at top-level (empty R buffer)
    if (
      length(buffer) == 0 && line %in% c(":r", ":python", ":py", ":scala", ":sql", ":sh")
    ) {
      language <- sub("^:", "", line)
      prompt_main <- repl_prompt(language)
      prompt_cont <- sub("([> ]+)$", "+ ", prompt_main)
      next
    }

    if (language == "r") {
      # buffer every R line
      buffer <- c(buffer, line)
      parsed <- try(parse(text = paste(buffer, collapse = "\n")), silent = TRUE)

      if (inherits(parsed, "try-error")) {
        # incomplete R block? keep reading
        if (grepl("unexpected end of input", parsed[1], fixed = TRUE)) {
          next
        }
        # real syntax error: show it, reset buffer
        cat("Syntax error:", parsed[1], "\n")
        buffer <- character()
        next
      }

      # complete R expression(s) - send them as one chunk
      code <- paste(buffer, collapse = "\n")
      res <- manager$cmd_run(code, "r")
      out <- trimws(res)
      if (length(out) > 0 && nzchar(out)) {
        cat(out, "\n")
      }
      buffer <- character()
    } else {
      # non-R: single-line send
      if (nzchar(line)) {
        res <- manager$cmd_run(line, language)
        out <- trimws(res)
        if (length(out) > 0 && nzchar(out)) cat(out, "\n")
      }
    }
  }
}

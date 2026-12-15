# Run a Command and Wait For Results

Run a Command and Wait For Results

## Usage

``` r
db_context_command_run_and_wait(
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
)
```

## Arguments

- cluster_id:

  The ID of the cluster to create the context for.

- context_id:

  The ID of the execution context.

- language:

  The language for the context. One of `python`, `sql`, `scala`, `r`.

- command:

  The command string to run.

- command_file:

  The path to a file containing the command to run.

- options:

  Named list of values used downstream. For example, a 'displayRowLimit'
  override (used in testing).

- parse_result:

  Boolean, determines if results are parsed automatically.

- host:

  Databricks workspace URL, defaults to calling
  [`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md).

- token:

  Databricks workspace token, defaults to calling
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md).

- poll_timeout:

  Maximum number of seconds to spend waiting for the command, including
  submission time. Defaults to `Inf`. The limit is checked between
  requests. A timeout stops polling and leaves the command running.
  Check its ID with
  [`db_context_command_status()`](https://databrickslabs.github.io/brickster/reference/db_context_command_status.md).

## Value

When `parse_result = FALSE`, the final command status as a list.
Otherwise the command text, a rendered image, or `NULL` after displaying
a table, HTML, or an error message.

## See also

Other Execution Context API:
[`db_context_command_cancel()`](https://databrickslabs.github.io/brickster/reference/db_context_command_cancel.md),
[`db_context_command_parse()`](https://databrickslabs.github.io/brickster/reference/db_context_command_parse.md),
[`db_context_command_run()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run.md),
[`db_context_command_status()`](https://databrickslabs.github.io/brickster/reference/db_context_command_status.md),
[`db_context_create()`](https://databrickslabs.github.io/brickster/reference/db_context_create.md),
[`db_context_destroy()`](https://databrickslabs.github.io/brickster/reference/db_context_destroy.md),
[`db_context_manager`](https://databrickslabs.github.io/brickster/reference/db_context_manager.md),
[`db_context_status()`](https://databrickslabs.github.io/brickster/reference/db_context_status.md),
[`db_repl()`](https://databrickslabs.github.io/brickster/reference/db_repl.md)

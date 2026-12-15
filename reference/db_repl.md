# Remote REPL to Databricks Cluster

Remote REPL to Databricks Cluster

## Usage

``` r
db_repl(
  cluster_id,
  language = c("r", "python", "py", "scala", "sql", "sh"),
  host = db_host(),
  token = db_token()
)
```

## Arguments

- cluster_id:

  Cluster ID for the execution context.

- language:

  One of `r`, `python` (or `py`), `scala`, `sql`, or `sh`.

- host:

  Databricks workspace URL, defaults to calling
  [`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md).

- token:

  Databricks workspace token, defaults to calling
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md).

## Value

Invisibly returns `NULL`.

## Details

`db_repl()` will take over the existing console and allow execution of
commands against a Databricks cluster. Before connecting, it checks that
huxtable (tables), magick and grid (images), and htmltools (HTML) can
load.

## See also

Other Execution Context API:
[`db_context_command_cancel()`](https://databrickslabs.github.io/brickster/reference/db_context_command_cancel.md),
[`db_context_command_parse()`](https://databrickslabs.github.io/brickster/reference/db_context_command_parse.md),
[`db_context_command_run()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run.md),
[`db_context_command_run_and_wait()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run_and_wait.md),
[`db_context_command_status()`](https://databrickslabs.github.io/brickster/reference/db_context_command_status.md),
[`db_context_create()`](https://databrickslabs.github.io/brickster/reference/db_context_create.md),
[`db_context_destroy()`](https://databrickslabs.github.io/brickster/reference/db_context_destroy.md),
[`db_context_manager`](https://databrickslabs.github.io/brickster/reference/db_context_manager.md),
[`db_context_status()`](https://databrickslabs.github.io/brickster/reference/db_context_status.md)

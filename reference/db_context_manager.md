# Databricks Execution Context Manager (R6 Class)

Databricks Execution Context Manager (R6 Class)

Databricks Execution Context Manager (R6 Class)

## Value

A new `databricks_context_manager` object.

The response from
[`db_context_destroy()`](https://databrickslabs.github.io/brickster/reference/db_context_destroy.md).

Command results

## Details

Use `db_context_manager$new()` to create an execution context and
`$cmd_run()` to run commands on a Databricks cluster.

## See also

Other Execution Context API:
[`db_context_command_cancel()`](https://databrickslabs.github.io/brickster/reference/db_context_command_cancel.md),
[`db_context_command_parse()`](https://databrickslabs.github.io/brickster/reference/db_context_command_parse.md),
[`db_context_command_run()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run.md),
[`db_context_command_run_and_wait()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run_and_wait.md),
[`db_context_command_status()`](https://databrickslabs.github.io/brickster/reference/db_context_command_status.md),
[`db_context_create()`](https://databrickslabs.github.io/brickster/reference/db_context_create.md),
[`db_context_destroy()`](https://databrickslabs.github.io/brickster/reference/db_context_destroy.md),
[`db_context_status()`](https://databrickslabs.github.io/brickster/reference/db_context_status.md),
[`db_repl()`](https://databrickslabs.github.io/brickster/reference/db_repl.md)

## Methods

### Public methods

- [`db_context_manager$new()`](#method-databricks_context_manager-new)

- [`db_context_manager$close()`](#method-databricks_context_manager-close)

- [`db_context_manager$cmd_run()`](#method-databricks_context_manager-cmd_run)

- [`db_context_manager$clone()`](#method-databricks_context_manager-clone)

------------------------------------------------------------------------

### Method [`new()`](https://rdrr.io/r/methods/new.html)

Create a new context manager object.

#### Usage

    db_context_manager$new(
      cluster_id,
      language = c("r", "python", "py", "scala", "sql", "sh"),
      host = db_host(),
      token = db_token()
    )

#### Arguments

- `cluster_id`:

  The ID of the cluster to execute command on.

- `language`:

  One of `r`, `python` (or `py`), `scala`, `sql`, or `sh`.

- `host`:

  Databricks workspace URL, defaults to calling
  [`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md).

- `token`:

  Databricks workspace token, defaults to calling
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md).

------------------------------------------------------------------------

### Method [`close()`](https://rdrr.io/r/base/connections.html)

Destroy the execution context

#### Usage

    db_context_manager$close()

------------------------------------------------------------------------

### Method `cmd_run()`

Execute a command against a Databricks cluster

#### Usage

    db_context_manager$cmd_run(
      cmd,
      language = c("r", "python", "py", "scala", "sql", "sh")
    )

#### Arguments

- `cmd`:

  code to execute against Databricks cluster

- `language`:

  Defaults to the language used when creating the manager.

------------------------------------------------------------------------

### Method `clone()`

The objects of this class are cloneable with this method.

#### Usage

    db_context_manager$clone(deep = FALSE)

#### Arguments

- `deep`:

  Whether to make a deep clone.

# Execute query with SQL Warehouse

Execute query with SQL Warehouse

## Usage

``` r
db_sql_query(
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
)
```

## Arguments

- warehouse_id:

  String, ID of warehouse upon which to execute a statement.

- statement:

  String, the SQL statement to execute. The statement can optionally be
  parameterized, see `parameters`.

- schema:

  String, sets default schema for statement execution, similar to
  `USE SCHEMA` in SQL.

- catalog:

  String, sets default catalog for statement execution, similar to
  `USE CATALOG` in SQL.

- parameters:

  List of Named Lists, parameters to pass into a SQL statement
  containing parameter markers.

  A parameter consists of a name, a value, and *optionally* a type. To
  represent a `NULL` value, the value field may be omitted or set to
  `NULL` explicitly.

  See
  [docs](https://docs.databricks.com/api/workspace/statementexecution/executestatement)
  for more details.

- row_limit:

  Integer, applies the given row limit to the statement's result set,
  but unlike the `LIMIT` clause in SQL, it also sets the `truncated`
  field in the response to indicate whether the result was trimmed due
  to the limit or not.

- byte_limit:

  Integer, applies the given byte limit to the statement's result size.
  Byte counts are based on internal data representations and might not
  match the final size in the requested format. If the result was
  truncated due to the byte limit, then `truncated` in the response is
  set to true. When using `EXTERNAL_LINKS` disposition, a default
  byte_limit of 100 GiB is applied if `byte_limit` is not explicitly
  set.

- wait_timeout:

  Initial wait timeout, default `"5s"`. See
  [`db_sql_exec_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_query.md).

- return_arrow:

  Boolean, determine if result is
  [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
  or arrow::Table.

- max_active_connections:

  Integer to decide on concurrent downloads.

- fetch_timeout:

  Integer, timeout in seconds for downloading each result chunk

- disposition:

  Disposition mode ("INLINE" or "EXTERNAL_LINKS"). INLINE results are
  fetched across all chunks up to `row_limit` and returned as a tibble
  with character columns and `NA_character_` for SQL nulls. Use
  `EXTERNAL_LINKS` for Arrow's native data types.

- host:

  Databricks workspace URL, defaults to calling
  [`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md).

- token:

  Databricks workspace token, defaults to calling
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md).

- show_progress:

  If `TRUE`, show progress updates during query execution (default:
  `TRUE`)

- query_tags:

  Optional named list of execution-level query tags, for example
  `list(team = "informatics", environment = "dev")`. Supply at most 20
  tags with unique, non-empty names and single string values. Use a
  `NULL` value for a key-only tag. `NULL` or
  [`list()`](https://rdrr.io/r/base/list.html) omits tags from the
  request. Tags are recorded in `system.query.history.query_tags`; they
  are distinct from the saved-query metadata `tags` in
  [`db_query_create()`](https://databrickslabs.github.io/brickster/reference/db_query_create.md).

- poll_timeout:

  Positive number of seconds to wait for SQL execution, measured from
  the start of this call. The default (`Inf`) waits indefinitely. The
  limit is checked between requests. A request in progress can finish
  later. Timing out stops local polling and leaves the statement
  running. Check the statement ID with
  [`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)
  before resubmitting.

## Value

[tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html) or
arrow::Table.

## See also

Other SQL Execution APIs:
[`db_sql_exec_cancel()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_cancel.md),
[`db_sql_exec_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_query.md),
[`db_sql_exec_result()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_result.md),
[`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)

# Execute SQL query and return results

Execute SQL query and return results

## Usage

``` r
# S4 method for class 'DatabricksConnection,character'
dbGetQuery(
  conn,
  statement,
  disposition = conn@disposition,
  show_progress = conn@show_progress,
  ...,
  query_tags = conn@query_tags,
  n = -1,
  row_limit = NULL,
  poll_timeout = Inf
)
```

## Arguments

- conn:

  A DatabricksConnection object

- statement:

  SQL statement to execute

- disposition:

  Query disposition mode. Defaults to the connection's `disposition`
  setting.

- show_progress:

  If `TRUE`, show progress updates during query execution. Defaults to
  the connection's `show_progress` setting.

- ...:

  Additional arguments passed to underlying query execution

- query_tags:

  Named list of execution-level query tags, as in
  [`db_sql_exec_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_query.md).
  Defaults to the connection's tags. An explicitly supplied list
  replaces all connection tags for this statement only; `NULL` or
  [`list()`](https://rdrr.io/r/base/list.html) omits tags for this
  statement.

- n:

  Maximum number of rows to return. Use `0` for the schema, or `-1` or
  `Inf` for all rows. If `row_limit` is also set, the smaller limit
  applies.

- row_limit:

  Integer, applies the given row limit to the statement's result set,
  but unlike the `LIMIT` clause in SQL, it also sets the `truncated`
  field in the response to indicate whether the result was trimmed due
  to the limit or not.

- poll_timeout:

  Positive number of seconds to wait for SQL execution, measured from
  the start of this call. The default (`Inf`) waits indefinitely. The
  limit is checked between requests. A request in progress can finish
  later. Timing out stops local polling and leaves the statement
  running. Check the statement ID with
  [`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)
  before resubmitting.

## Value

A data frame with up to `n` rows. `INLINE` results contain character
columns with `NA_character_` for SQL nulls. Use `EXTERNAL_LINKS` to
retrieve typed columns.

## See also

Other DBI Methods:
[`dbClearResult,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbClearResult-DatabricksResult-method.md),
[`dbColumnInfo,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbColumnInfo-DatabricksResult-method.md),
[`dbConnect,DatabricksDriver-method`](https://databrickslabs.github.io/brickster/reference/dbConnect-DatabricksDriver-method.md),
[`dbExecute,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExecute-DatabricksConnection-character-method.md),
[`dbFetch,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbFetch-DatabricksResult-method.md),
[`dbGetRowCount,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowCount-DatabricksResult-method.md),
[`dbGetRowsAffected,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowsAffected-DatabricksResult-method.md),
[`dbGetStatement,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetStatement-DatabricksResult-method.md),
[`dbHasCompleted,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbHasCompleted-DatabricksResult-method.md),
[`dbIsValid,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbIsValid-DatabricksResult-method.md),
[`dbSendQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendQuery-DatabricksConnection-character-method.md),
[`dbSendStatement,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendStatement-DatabricksConnection-character-method.md)

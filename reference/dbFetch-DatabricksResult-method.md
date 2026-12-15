# Fetch results from Databricks query

Fetch results from Databricks query

## Usage

``` r
# S4 method for class 'DatabricksResult'
dbFetch(
  res,
  n = -1,
  show_progress = res@connection@show_progress,
  ...,
  poll_timeout = Inf
)
```

## Arguments

- res:

  A DatabricksResult object

- n:

  Maximum number of rows to fetch. Use `-1`, `Inf` or `NA` for all
  remaining rows.

- show_progress:

  If `TRUE`, show progress updates during result fetching. Defaults to
  the connection's `show_progress` setting.

- ...:

  Additional arguments (ignored)

- poll_timeout:

  Positive number of seconds to wait for SQL execution, measured from
  the start of this call. The default (`Inf`) waits indefinitely. The
  limit is checked between requests. A request in progress can finish
  later. Timing out stops local polling and leaves the statement
  running. Check the statement ID with
  [`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)
  before resubmitting.

## Value

A data frame with up to `n` rows. `INLINE` columns contain text with
`NA_character_` for SQL nulls.

## Details

Each fetch resumes at the first unread row. Fetching zero rows returns
the schema without advancing the result. After the final row, further
fetches return an empty data frame with the same columns. If polling
times out, call
[`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html) again on the
same result to resume waiting without submitting the statement again.

## See also

Other DBI Methods:
[`dbClearResult,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbClearResult-DatabricksResult-method.md),
[`dbColumnInfo,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbColumnInfo-DatabricksResult-method.md),
[`dbConnect,DatabricksDriver-method`](https://databrickslabs.github.io/brickster/reference/dbConnect-DatabricksDriver-method.md),
[`dbExecute,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExecute-DatabricksConnection-character-method.md),
[`dbGetQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbGetQuery-DatabricksConnection-character-method.md),
[`dbGetRowCount,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowCount-DatabricksResult-method.md),
[`dbGetRowsAffected,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowsAffected-DatabricksResult-method.md),
[`dbGetStatement,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetStatement-DatabricksResult-method.md),
[`dbHasCompleted,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbHasCompleted-DatabricksResult-method.md),
[`dbIsValid,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbIsValid-DatabricksResult-method.md),
[`dbSendQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendQuery-DatabricksConnection-character-method.md),
[`dbSendStatement,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendStatement-DatabricksConnection-character-method.md)

# Send statement to Databricks

Send statement to Databricks

## Usage

``` r
# S4 method for class 'DatabricksConnection,character'
dbSendStatement(
  conn,
  statement,
  ...,
  query_tags = conn@query_tags,
  poll_timeout = Inf
)
```

## Arguments

- conn:

  A DatabricksConnection object

- statement:

  SQL statement

- ...:

  Additional arguments (ignored)

- query_tags:

  Named list of execution-level query tags, as in
  [`db_sql_exec_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_query.md).
  Defaults to the connection's tags. An explicitly supplied list
  replaces all connection tags for this statement only; `NULL` or
  [`list()`](https://rdrr.io/r/base/list.html) omits tags for this
  statement.

- poll_timeout:

  Positive number of seconds to wait for SQL execution, measured from
  the start of this call. The default (`Inf`) waits indefinitely. The
  limit is checked between requests. A request in progress can finish
  later. Timing out stops local polling and leaves the statement
  running. Check the statement ID with
  [`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)
  before resubmitting.

## Value

A DatabricksResult object

## Details

Waits for completion and raises SQL errors before returning. Use
[`DBI::dbSendQuery()`](https://dbi.r-dbi.org/reference/dbSendQuery.html)
for asynchronous queries that return data.

## See also

Other DBI Methods:
[`dbClearResult,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbClearResult-DatabricksResult-method.md),
[`dbColumnInfo,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbColumnInfo-DatabricksResult-method.md),
[`dbConnect,DatabricksDriver-method`](https://databrickslabs.github.io/brickster/reference/dbConnect-DatabricksDriver-method.md),
[`dbExecute,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExecute-DatabricksConnection-character-method.md),
[`dbFetch,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbFetch-DatabricksResult-method.md),
[`dbGetQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbGetQuery-DatabricksConnection-character-method.md),
[`dbGetRowCount,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowCount-DatabricksResult-method.md),
[`dbGetRowsAffected,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowsAffected-DatabricksResult-method.md),
[`dbGetStatement,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetStatement-DatabricksResult-method.md),
[`dbHasCompleted,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbHasCompleted-DatabricksResult-method.md),
[`dbIsValid,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbIsValid-DatabricksResult-method.md),
[`dbSendQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendQuery-DatabricksConnection-character-method.md)

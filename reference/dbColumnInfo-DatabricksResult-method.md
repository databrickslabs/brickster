# Get column information from result

Get column information from result

## Usage

``` r
# S4 method for class 'DatabricksResult'
dbColumnInfo(res, ..., poll_timeout = Inf)
```

## Arguments

- res:

  A DatabricksResult object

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

A data.frame with column names and types

## Details

Waits for the query to finish without consuming any result rows.

## See also

Other DBI Methods:
[`dbClearResult,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbClearResult-DatabricksResult-method.md),
[`dbConnect,DatabricksDriver-method`](https://databrickslabs.github.io/brickster/reference/dbConnect-DatabricksDriver-method.md),
[`dbExecute,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExecute-DatabricksConnection-character-method.md),
[`dbFetch,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbFetch-DatabricksResult-method.md),
[`dbGetQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbGetQuery-DatabricksConnection-character-method.md),
[`dbGetRowCount,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowCount-DatabricksResult-method.md),
[`dbGetRowsAffected,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetRowsAffected-DatabricksResult-method.md),
[`dbGetStatement,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbGetStatement-DatabricksResult-method.md),
[`dbHasCompleted,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbHasCompleted-DatabricksResult-method.md),
[`dbIsValid,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbIsValid-DatabricksResult-method.md),
[`dbSendQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendQuery-DatabricksConnection-character-method.md),
[`dbSendStatement,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendStatement-DatabricksConnection-character-method.md)

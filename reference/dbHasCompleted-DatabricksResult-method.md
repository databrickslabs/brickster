# Check if a result has unread rows

Check if a result has unread rows

## Usage

``` r
# S4 method for class 'DatabricksResult'
dbHasCompleted(res, ...)
```

## Arguments

- res:

  A DatabricksResult object

- ...:

  Additional arguments (ignored)

## Value

`TRUE` for statements or when all result rows have been fetched.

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
[`dbIsValid,DatabricksResult-method`](https://databrickslabs.github.io/brickster/reference/dbIsValid-DatabricksResult-method.md),
[`dbSendQuery,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendQuery-DatabricksConnection-character-method.md),
[`dbSendStatement,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbSendStatement-DatabricksConnection-character-method.md)

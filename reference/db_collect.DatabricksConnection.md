# Collect query results with proper progress timing for Databricks

Collect query results with proper progress timing for Databricks

## Usage

``` r
# S3 method for class 'DatabricksConnection'
db_collect(
  con,
  sql,
  n = -1,
  warn_incomplete = TRUE,
  show_progress = con@show_progress,
  ...
)
```

## Arguments

- con:

  A DatabricksConnection object

- sql:

  SQL query to execute

- n:

  Maximum number of rows to collect (-1 for all)

- warn_incomplete:

  Whether to warn if results were truncated

- show_progress:

  If `TRUE`, show progress updates during collection. Defaults to the
  connection's `show_progress` setting.

- ...:

  Additional arguments

## Value

A data frame with query results

## See also

Other dbplyr methods:
[`copy_to.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/copy_to.DatabricksConnection.md),
[`dbplyr_edition.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/dbplyr_edition.DatabricksConnection.md),
[`sql_query_fields.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_fields.DatabricksConnection.md),
[`sql_query_save.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_save.DatabricksConnection.md),
[`sql_table_analyze.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_table_analyze.DatabricksConnection.md),
[`sql_translation.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_translation.DatabricksConnection.md)

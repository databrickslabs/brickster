# Discover fields with a zero-row query

Discover fields with a zero-row query

## Usage

``` r
# S3 method for class 'DatabricksConnection'
sql_query_fields(con, sql, ...)
```

## Arguments

- con:

  A DatabricksConnection object

- sql:

  SQL query to discover fields for

- ...:

  Additional arguments (ignored)

## Value

SQL object for field discovery

## See also

Other dbplyr methods:
[`copy_to.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/copy_to.DatabricksConnection.md),
[`db_collect.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/db_collect.DatabricksConnection.md),
[`dbplyr_edition.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/dbplyr_edition.DatabricksConnection.md),
[`sql_query_save.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_save.DatabricksConnection.md),
[`sql_table_analyze.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_table_analyze.DatabricksConnection.md),
[`sql_translation.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_translation.DatabricksConnection.md)

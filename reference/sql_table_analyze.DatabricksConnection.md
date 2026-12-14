# Handle table analysis for Databricks

Handle table analysis for Databricks

## Usage

``` r
# S3 method for class 'DatabricksConnection'
sql_table_analyze(con, table, ...)
```

## Arguments

- con:

  A DatabricksConnection object

- table:

  Table name to analyze

- ...:

  Additional arguments (ignored)

## Value

SQL statement for table analysis

## See also

Other dbplyr methods:
[`copy_to.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/copy_to.DatabricksConnection.md),
[`db_collect.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/db_collect.DatabricksConnection.md),
[`dbplyr_edition.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/dbplyr_edition.DatabricksConnection.md),
[`sql_query_fields.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_fields.DatabricksConnection.md),
[`sql_query_save.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_save.DatabricksConnection.md),
[`sql_translation.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_translation.DatabricksConnection.md)

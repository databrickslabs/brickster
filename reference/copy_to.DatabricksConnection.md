# Copy data frame to Databricks as table or view

Copy data frame to Databricks as table or view

## Usage

``` r
# S3 method for class 'DatabricksConnection'
copy_to(
  dest,
  df,
  name = deparse(substitute(df)),
  overwrite = FALSE,
  temporary = TRUE,
  ...
)
```

## Arguments

- dest:

  A DatabricksConnection object

- df:

  Data frame to copy

- name:

  Name for the table/view

- overwrite:

  Whether to overwrite existing table/view

- temporary:

  Use `FALSE` to create a persistent table. The SQL Statement Execution
  API does not support the default `TRUE` for temporary tables.

- ...:

  Additional arguments passed to dbWriteTable

## Value

dbplyr table reference

## See also

Other dbplyr methods:
[`db_collect.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/db_collect.DatabricksConnection.md),
[`dbplyr_edition.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/dbplyr_edition.DatabricksConnection.md),
[`sql_query_fields.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_fields.DatabricksConnection.md),
[`sql_query_save.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_save.DatabricksConnection.md),
[`sql_table_analyze.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_table_analyze.DatabricksConnection.md),
[`sql_translation.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_translation.DatabricksConnection.md)

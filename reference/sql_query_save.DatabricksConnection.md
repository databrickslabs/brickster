# Create temporary views and tables in Databricks

Create temporary views and tables in Databricks

## Usage

``` r
# S3 method for class 'DatabricksConnection'
sql_query_save(con, sql, name, temporary = TRUE, ...)
```

## Arguments

- con:

  A DatabricksConnection object

- sql:

  SQL query to save as table/view

- name:

  Name for the temporary view or table

- temporary:

  Generate SQL for a temporary view (`TRUE`) or a persistent table
  (`FALSE`). A temporary view is only visible in the script that creates
  it. Use `FALSE` to access the table in later calls.

- ...:

  Additional arguments (ignored)

## Value

A SQL string to create the requested table or view.

## See also

Other dbplyr methods:
[`copy_to.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/copy_to.DatabricksConnection.md),
[`db_collect.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/db_collect.DatabricksConnection.md),
[`dbplyr_edition.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/dbplyr_edition.DatabricksConnection.md),
[`sql_query_fields.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_query_fields.DatabricksConnection.md),
[`sql_table_analyze.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_table_analyze.DatabricksConnection.md),
[`sql_translation.DatabricksConnection()`](https://databrickslabs.github.io/brickster/reference/sql_translation.DatabricksConnection.md)

# Check if table exists in Databricks

Check if table exists in Databricks

## Usage

``` r
# S4 method for class 'DatabricksConnection,character'
dbExistsTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  Table name to check. Use `schema.table`, `catalog.schema.table` or
  [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) for a qualified
  table name.

- ...:

  Additional arguments (ignored)

## Value

`TRUE` if the table exists or `FALSE` if the warehouse reports a missing
table or view. Other errors, including permission failures, propagate.

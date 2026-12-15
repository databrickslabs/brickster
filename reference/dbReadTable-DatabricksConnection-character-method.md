# Read a Databricks table

Read a Databricks table

## Usage

``` r
# S4 method for class 'DatabricksConnection,character'
dbReadTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A table name, `schema.table` or `catalog.schema.table`. Use
  [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) for literal
  dots in a component or
  [`DBI::SQL()`](https://dbi.r-dbi.org/reference/SQL.html) for an
  already quoted table name.

- ...:

  Additional arguments passed to
  [`DBI::dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html).
  To limit rows, supply `name` explicitly so R does not partially match
  `n` to `name`, as in `dbReadTable(conn, name = "orders", n = 100)`.

## Value

A data.frame with table contents

## See also

Other DBI table reads:
[`dbReadTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbReadTable-DatabricksConnection-AsIs-method.md),
[`dbReadTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbReadTable-DatabricksConnection-Id-method.md)

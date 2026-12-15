# Read a Databricks table (AsIs method)

Read a Databricks table (AsIs method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,AsIs'
dbReadTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A table name wrapped in [`I()`](https://rdrr.io/r/base/AsIs.html).

- ...:

  Additional arguments passed to
  [`DBI::dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html).
  To limit rows, supply `name` explicitly so R does not partially match
  `n` to `name`, as in `dbReadTable(conn, name = "orders", n = 100)`.

## Value

A data.frame with table contents

## See also

Other DBI table reads:
[`dbReadTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbReadTable-DatabricksConnection-Id-method.md),
[`dbReadTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbReadTable-DatabricksConnection-character-method.md)

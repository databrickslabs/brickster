# Read a Databricks table (Id method)

Read a Databricks table (Id method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,Id'
dbReadTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) with the
  components of the table name.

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
[`dbReadTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbReadTable-DatabricksConnection-character-method.md)

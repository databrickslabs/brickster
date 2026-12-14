# Quote identifiers for Databricks SQL

Quote identifiers for Databricks SQL

## Usage

``` r
# S4 method for class 'DatabricksConnection,character'
dbQuoteIdentifier(conn, x, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- x:

  Character vector of identifiers to quote. Three-part names are
  interpreted as `catalog.schema.table`. Use
  [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) to specify
  components explicitly, including names that contain literal dots.

- ...:

  Additional arguments (ignored)

## Value

SQL object with quoted identifiers

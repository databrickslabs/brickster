# List tables in the connection's catalog and schema

List tables in the connection's catalog and schema

## Usage

``` r
# S4 method for class 'DatabricksConnection'
dbListTables(conn, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- ...:

  Additional arguments (ignored)

## Value

Character vector of table names

## See also

Other DBI table metadata:
[`dbExistsTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-AsIs-method.md),
[`dbExistsTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-Id-method.md),
[`dbExistsTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-character-method.md),
[`dbListFields,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-AsIs-method.md),
[`dbListFields,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-Id-method.md),
[`dbListFields,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-character-method.md)

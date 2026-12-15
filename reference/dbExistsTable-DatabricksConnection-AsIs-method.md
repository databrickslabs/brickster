# Check if table exists (AsIs method)

Check if table exists (AsIs method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,AsIs'
dbExistsTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A table name wrapped in [`I()`](https://rdrr.io/r/base/AsIs.html).

- ...:

  Additional arguments (ignored)

## Value

`TRUE` if the table exists or `FALSE` if the warehouse reports a missing
table or view. Other errors, including permission failures, propagate.

## See also

Other DBI table metadata:
[`dbExistsTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-Id-method.md),
[`dbExistsTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-character-method.md),
[`dbListFields,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-AsIs-method.md),
[`dbListFields,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-Id-method.md),
[`dbListFields,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-character-method.md),
[`dbListTables,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbListTables-DatabricksConnection-method.md)

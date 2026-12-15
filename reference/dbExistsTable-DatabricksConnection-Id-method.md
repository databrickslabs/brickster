# Check if table exists (Id method)

Check if table exists (Id method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,Id'
dbExistsTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) with the
  components of the table name.

- ...:

  Additional arguments (ignored)

## Value

`TRUE` if the table exists or `FALSE` if the warehouse reports a missing
table or view. Other errors, including permission failures, propagate.

## See also

Other DBI table metadata:
[`dbExistsTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-AsIs-method.md),
[`dbExistsTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-character-method.md),
[`dbListFields,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-AsIs-method.md),
[`dbListFields,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-Id-method.md),
[`dbListFields,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-character-method.md),
[`dbListTables,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbListTables-DatabricksConnection-method.md)

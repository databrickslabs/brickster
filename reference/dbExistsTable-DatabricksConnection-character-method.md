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

  A table name, `schema.table` or `catalog.schema.table`. Use
  [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) for literal
  dots in a component or
  [`DBI::SQL()`](https://dbi.r-dbi.org/reference/SQL.html) for an
  already quoted table name.

- ...:

  Additional arguments (ignored)

## Value

`TRUE` if the table exists or `FALSE` if the warehouse reports a missing
table or view. Other errors, including permission failures, propagate.

## See also

Other DBI table metadata:
[`dbExistsTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-AsIs-method.md),
[`dbExistsTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-Id-method.md),
[`dbListFields,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-AsIs-method.md),
[`dbListFields,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-Id-method.md),
[`dbListFields,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-character-method.md),
[`dbListTables,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbListTables-DatabricksConnection-method.md)

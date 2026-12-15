# List column names of a Databricks table

List column names of a Databricks table

## Usage

``` r
# S4 method for class 'DatabricksConnection,character'
dbListFields(conn, name, ...)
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

Character vector of column names

## See also

Other DBI table metadata:
[`dbExistsTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-AsIs-method.md),
[`dbExistsTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-Id-method.md),
[`dbExistsTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-character-method.md),
[`dbListFields,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-AsIs-method.md),
[`dbListFields,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-Id-method.md),
[`dbListTables,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbListTables-DatabricksConnection-method.md)

# Remove a Databricks table

Remove a Databricks table

## Usage

``` r
# S4 method for class 'DatabricksConnection,character'
dbRemoveTable(conn, name, ...)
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

`TRUE` invisibly on success

## See also

Other DBI table writes:
[`dbAppendTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbAppendTable-DatabricksConnection-Id-data.frame-method.md),
[`dbAppendTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbAppendTable-DatabricksConnection-character-data.frame-method.md),
[`dbCreateTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbCreateTable-DatabricksConnection-AsIs-method.md),
[`dbCreateTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbCreateTable-DatabricksConnection-Id-method.md),
[`dbCreateTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbCreateTable-DatabricksConnection-character-method.md),
[`dbDataType,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbDataType-DatabricksConnection-method.md),
[`dbRemoveTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-AsIs-method.md),
[`dbRemoveTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-Id-method.md),
[`dbWriteTable,DatabricksConnection,AsIs,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-AsIs-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-Id-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-character-data.frame-method.md)

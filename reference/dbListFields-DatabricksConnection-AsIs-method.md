# List column names of a Databricks table (AsIs method)

List column names of a Databricks table (AsIs method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,AsIs'
dbListFields(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A table name wrapped in [`I()`](https://rdrr.io/r/base/AsIs.html).

- ...:

  Additional arguments (ignored)

## Value

Character vector of column names

## See also

Other DBI table metadata:
[`dbExistsTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-AsIs-method.md),
[`dbExistsTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-Id-method.md),
[`dbExistsTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-character-method.md),
[`dbListFields,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-Id-method.md),
[`dbListFields,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-character-method.md),
[`dbListTables,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbListTables-DatabricksConnection-method.md)

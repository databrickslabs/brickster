# List column names of a Databricks table (Id method)

List column names of a Databricks table (Id method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,Id'
dbListFields(conn, name, ...)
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

Character vector of column names

## See also

Other DBI table metadata:
[`dbExistsTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-AsIs-method.md),
[`dbExistsTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-Id-method.md),
[`dbExistsTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbExistsTable-DatabricksConnection-character-method.md),
[`dbListFields,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-AsIs-method.md),
[`dbListFields,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbListFields-DatabricksConnection-character-method.md),
[`dbListTables,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbListTables-DatabricksConnection-method.md)

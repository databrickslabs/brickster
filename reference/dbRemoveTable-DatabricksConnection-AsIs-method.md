# Remove a Databricks table (AsIs method)

Remove a Databricks table (AsIs method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,AsIs'
dbRemoveTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A table name wrapped in [`I()`](https://rdrr.io/r/base/AsIs.html).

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
[`dbRemoveTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-Id-method.md),
[`dbRemoveTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-character-method.md),
[`dbWriteTable,DatabricksConnection,AsIs,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-AsIs-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-Id-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-character-data.frame-method.md)

# Create an empty Databricks table (Id method)

Create an empty Databricks table (Id method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,Id'
dbCreateTable(conn, name, fields, ..., row.names = NULL, temporary = FALSE)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  A [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) with the
  components of the table name.

- fields:

  Either a named character vector of types or a data frame

- ...:

  Additional arguments (ignored)

- row.names:

  Ignored. Included for DBI compatibility.

- temporary:

  Use `FALSE` for a persistent table. Separate calls on the same
  connection do not share a SQL session. To use a temporary table,
  create and query it in a single script with
  [`DBI::dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html).

## Value

`TRUE` invisibly on success

## See also

Other DBI table writes:
[`dbAppendTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbAppendTable-DatabricksConnection-Id-data.frame-method.md),
[`dbAppendTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbAppendTable-DatabricksConnection-character-data.frame-method.md),
[`dbCreateTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbCreateTable-DatabricksConnection-AsIs-method.md),
[`dbCreateTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbCreateTable-DatabricksConnection-character-method.md),
[`dbDataType,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbDataType-DatabricksConnection-method.md),
[`dbRemoveTable,DatabricksConnection,AsIs-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-AsIs-method.md),
[`dbRemoveTable,DatabricksConnection,Id-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-Id-method.md),
[`dbRemoveTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-character-method.md),
[`dbWriteTable,DatabricksConnection,AsIs,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-AsIs-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-Id-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-character-data.frame-method.md)

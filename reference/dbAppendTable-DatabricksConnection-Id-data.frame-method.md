# Append rows to an existing Databricks table (Id method)

Append rows to an existing Databricks table (Id method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,Id,data.frame'
dbAppendTable(conn, name, value, ..., row.names = FALSE)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  Table name as Id object

- value:

  Data frame to write. Inline writes store multi-column matrices and
  lists of vectors as `ARRAY`, and data frame columns and named list
  records as `STRUCT`. Use `NULL` for a missing array and a typed empty
  vector such as [`integer()`](https://rdrr.io/r/base/integer.html) for
  an empty array. Lists of scalars remain strings and lists of raw
  vectors remain binary. For all-singleton arrays, declare the column in
  `field.types` when creating the table. Appends use the destination
  schema to order struct fields.

- ...:

  Additional arguments

- row.names:

  If `TRUE`, preserve row names as a column

## Value

`TRUE` invisibly on success

## See also

Other DBI table writes:
[`dbAppendTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbAppendTable-DatabricksConnection-character-data.frame-method.md),
[`dbDataType,DatabricksConnection-method`](https://databrickslabs.github.io/brickster/reference/dbDataType-DatabricksConnection-method.md),
[`dbWriteTable,DatabricksConnection,AsIs,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-AsIs-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-Id-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-character-data.frame-method.md)

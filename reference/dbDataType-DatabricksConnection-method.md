# Map R data types to Databricks SQL types

Map R data types to Databricks SQL types

## Usage

``` r
# S4 method for class 'DatabricksConnection'
dbDataType(dbObj, obj, ...)
```

## Arguments

- dbObj:

  A DatabricksConnection object

- obj:

  A data frame or list of R columns. Multi-column matrices and lists of
  vectors map to `ARRAY`. Data frame columns and named records map to
  `STRUCT`. Lists of raw vectors map to `BINARY`. Plain lists of scalar
  values keep their existing `STRING` mapping.

- ...:

  Additional arguments (ignored)

## Value

Character vector of SQL type names

## See also

Other DBI table writes:
[`dbAppendTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbAppendTable-DatabricksConnection-Id-data.frame-method.md),
[`dbAppendTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbAppendTable-DatabricksConnection-character-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,AsIs,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-AsIs-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-Id-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,character,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-character-data.frame-method.md)

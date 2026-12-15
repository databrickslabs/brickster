# Write a data frame to a Databricks table

Write a data frame to a Databricks table

## Usage

``` r
# S4 method for class 'DatabricksConnection,character,data.frame'
dbWriteTable(
  conn,
  name,
  value,
  overwrite = FALSE,
  append = FALSE,
  row.names = FALSE,
  temporary = FALSE,
  field.types = NULL,
  staging_volume = NULL,
  show_progress = conn@show_progress,
  ...
)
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

- value:

  Data frame to write. Inline writes store multi-column matrices and
  lists of vectors as `ARRAY`, and data frame columns and named list
  records as `STRUCT`. Use `NULL` for a missing array and a typed empty
  vector such as [`integer()`](https://rdrr.io/r/base/integer.html) for
  an empty array. Lists of scalars remain strings and lists of raw
  vectors remain binary. For all-singleton arrays, declare the column in
  `field.types` when creating the table. Appends use the destination
  schema to order struct fields.

- overwrite:

  If `TRUE`, replace the destination in one statement. With explicit
  `field.types`, this first loads a managed staging table in the same
  schema and replaces the target with a `DEEP CLONE`. This requires
  table creation privileges, clone support and extra storage. The
  staging table inherits schema access. Readers with inherited
  privileges may see rows without the destination's filters or masks.
  Cleanup runs on exit and warns with the table name if it fails.

- append:

  If `TRUE`, append to existing table

- row.names:

  If `TRUE`, store row names in `row_names` for a
  [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) and
  `.row_names` for other names.

- temporary:

  Use `FALSE` for a persistent table. Separate calls on the same
  connection do not share a SQL session. To use a temporary table,
  create and query it in a single script with
  [`DBI::dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html).

- field.types:

  Named character vector of SQL types for columns when creating or
  replacing a table. Unspecified columns use
  [`DBI::dbDataType()`](https://dbi.r-dbi.org/reference/dbDataType.html).
  Volume writes without overrides infer types from Parquet. Databricks
  validates SQL types and enforces the declared schema, including
  `CHAR`/`VARCHAR` length limits. Appends use the existing table schema.

- staging_volume:

  Unity Catalog volume path for Parquet staging. Defaults to the
  connection's volume. Required above 50,000 rows.

- show_progress:

  If `TRUE`, show progress updates while writing. Defaults to the
  connection's `show_progress` setting.

- ...:

  Additional arguments.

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
[`dbRemoveTable,DatabricksConnection,character-method`](https://databrickslabs.github.io/brickster/reference/dbRemoveTable-DatabricksConnection-character-method.md),
[`dbWriteTable,DatabricksConnection,AsIs,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-AsIs-data.frame-method.md),
[`dbWriteTable,DatabricksConnection,Id,data.frame-method`](https://databrickslabs.github.io/brickster/reference/dbWriteTable-DatabricksConnection-Id-data.frame-method.md)

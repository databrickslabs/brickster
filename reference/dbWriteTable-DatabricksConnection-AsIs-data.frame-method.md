# Write table to Databricks (AsIs name signature)

Write table to Databricks (AsIs name signature)

## Usage

``` r
# S4 method for class 'DatabricksConnection,AsIs,data.frame'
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

  DatabricksConnection object

- name:

  Table name as AsIs object (from I())

- value:

  Data frame to write

- overwrite:

  If `TRUE`, replace the destination in one statement. With explicit
  `field.types`, this first loads a managed staging table in the same
  schema and replaces the target with a `DEEP CLONE`. This requires
  table creation privileges, clone support and extra storage. The
  staging table is dropped on exit.

- append:

  If `TRUE`, append to existing table

- row.names:

  If `TRUE`, preserve row names as a column

- temporary:

  If `TRUE`, create temporary table (NOT SUPPORTED - will error)

- field.types:

  Named character vector of SQL types for columns when creating or
  replacing a table. Unspecified columns use
  [`DBI::dbDataType()`](https://dbi.r-dbi.org/reference/dbDataType.html).
  Volume writes without overrides infer types from Parquet. Databricks
  validates SQL types and enforces the declared schema, including
  `CHAR`/`VARCHAR` length limits. Appends use the existing table schema.

- staging_volume:

  Optional volume path for large dataset staging

- show_progress:

  If `TRUE`, show progress updates while writing. Defaults to the
  connection's `show_progress` setting.

- ...:

  Additional arguments.

## Value

`TRUE` invisibly on success

# \`{DBI}\`/\`{dbplyr}\` backend

## Motivation

Connecting to Databricks SQL Warehouses *typically* involves using one
of the methods below:

[TABLE]

That leaves a void for something that is:

- Native to R

- Easy to install

- Acceptable performance (or better)

- Handles bulk uploads efficiently

- Supports OAuth U2M (no tokens!)

[brickster](https://github.com/databrickslabs/brickster) now provides
both [DBI](https://dbi.r-dbi.org) and
[dbplyr](https://dbplyr.tidyverse.org/) backends for working with
Databricks SQL warehouses.

It uses the [Statement Execution
API](https://docs.databricks.com/api/statement-execution/v1/statement-execution)
in combination with the [Files
API](https://docs.databricks.com/api/workspace/files) (the latter
specifically for large data uploads).

## Connecting to a Warehouse

Connecting to a Databricks SQL warehouse requires creating a
[DBI](https://dbi.r-dbi.org) connection:

``` r

library(brickster)
library(DBI)
library(dplyr)
library(dbplyr)

# Create connection to SQL warehouse
con <- dbConnect(
  drv = DatabricksSQL(),
  warehouse_id = "<your_warehouse_id>",
  catalog = "samples",
  show_progress = FALSE
)
```

## Query tags

Use `query_tags` to attribute SQL executions to a team, project, or
environment:

``` r

trips <- db_sql_query(
  warehouse_id = "<your_warehouse_id>",
  statement = "SELECT * FROM samples.nyctaxi.trips LIMIT 10",
  query_tags = list(team = "informatics", project = "disease_surveillance")
)
```

[`db_sql_exec_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_query.md)
accepts the same tags.

For DBI, set defaults when connecting:

``` r

con <- dbConnect(
  DatabricksSQL(),
  warehouse_id = "<your_warehouse_id>",
  query_tags = list(team = "informatics", environment = "dev")
)

# Uses the connection defaults
dbGetQuery(con, "SELECT 1")

# Replaces all defaults for this statement only
dbGetQuery(con, "SELECT 1", query_tags = list(project = "ad_hoc"))

# Omits tags for this statement only
dbGetQuery(con, "SELECT 1", query_tags = NULL)
```

Overrides also work with
[`dbSendQuery()`](https://dbi.r-dbi.org/reference/dbSendQuery.html),
[`dbExecute()`](https://dbi.r-dbi.org/reference/dbExecute.html), and
[`dbSendStatement()`](https://dbi.r-dbi.org/reference/dbSendStatement.html).
The next call uses the connection defaults again.

With access to `system.query.history`, inspect the submitted tags:

``` r

dbGetQuery(con, "
  SELECT statement_id, statement_text, query_tags
  FROM system.query.history
  WHERE query_tags['team'] = 'informatics'
  ORDER BY start_time DESC
  LIMIT 20
")
```

Learn more in the [Databricks query tags
documentation](https://docs.databricks.com/aws/en/sql/user/queries/query-tags).

## `{DBI}` Backend

### Reading Data

Execute SQL directly and return results as data frames:

``` r

trips <- dbGetQuery(con, "SELECT * FROM samples.nyctaxi.trips LIMIT 10")
```

Use `dbGetQuery(con, sql, n = 100)` for just the first 100 rows. To work
through a larger result in batches, send the query once and fetch
successive pages. Each call to
[`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html) waits for
the query if necessary and resumes at the next unread row. Databricks
sends whole chunks, so even a small fetch can download a large chunk.
Subsequent calls reuse its unread rows. If the server omits chunk
offsets, brickster downloads one chunk at a time for partial fetches.
Fetching all remaining rows still allows parallel downloads.

``` r

process_trips <- function(con, process_batch) {
  res <- dbSendQuery(con, "SELECT * FROM samples.nyctaxi.trips LIMIT 25000")
  on.exit(dbClearResult(res))

  while (!dbHasCompleted(res)) {
    batch <- dbFetch(res, n = 10000)
    process_batch(batch)
  }
  dbGetRowCount(res)
}
process_trips(con, function(batch) print(nrow(batch)))
```

Use `dbFetch(res, n = 0)` to inspect the columns without consuming rows.
For `dbGetQuery(con, sql, n = 0)`, brickster requests at most one row
from the warehouse and returns just the schema.
[`dbHasCompleted()`](https://dbi.r-dbi.org/reference/dbHasCompleted.html)
becomes `TRUE` once all rows have been fetched. Use
[`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)
with the statement ID to check execution separately.

Use `dbGetQuery(con, sql, poll_timeout = 60)` to stop checking for
completion after a minute. The default is `Inf`. The limit includes time
spent submitting the statement and is checked between requests. The
initial `wait_timeout` and the timeout for downloading each chunk are
separate settings.

A polling timeout leaves the statement running on the warehouse. Check
the statement ID in the error with
[`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)
before submitting a write again. For asynchronous queries, call
`dbFetch(res, poll_timeout = 60)` again on the same result to resume
waiting.

`INLINE` results use character columns. This preserves the exact text of
large integers and decimals, with `NA_character_` for SQL nulls. The
default `EXTERNAL_LINKS` mode uses Arrow data types.

You can refer to tables with
[`Id()`](https://dbi.r-dbi.org/reference/Id.html),
[`I()`](https://rdrr.io/r/base/AsIs.html), or a character string.

``` r

# List available tables
tables <- dbListTables(con)

# Check if specific table exists
dbExistsTable(con, "samples.nyctaxi.trips")
dbExistsTable(con, I("samples.nyctaxi.trips"))
dbExistsTable(con, Id("samples", "nyctaxi", "trips"))

# Get column information
dbListFields(con, "samples.nyctaxi.trips")
dbListFields(con, I("samples.nyctaxi.trips"))
dbListFields(con, Id("samples", "nyctaxi", "trips"))
```

### Executing statements

[`dbSendStatement()`](https://dbi.r-dbi.org/reference/dbSendStatement.html)
waits for the warehouse to finish and reports SQL errors before it
returns. Release the result with
[`dbClearResult()`](https://dbi.r-dbi.org/reference/dbClearResult.html).
Use [`dbSendQuery()`](https://dbi.r-dbi.org/reference/dbSendQuery.html)
for asynchronous queries and
[`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html) to retrieve
rows.

### Writing Data

When writing data (append, overwrite, etc) there are two possible
behaviours:

1.  In-line SQL statement write
2.  Stage `.parquet` files to a Volume directory, then use `INSERT INTO`
    or `CREATE TABLE AS SELECT` (CTAS) with `READ_FILES` as the data
    source

For data larger than 50k rows
[brickster](https://github.com/databrickslabs/brickster) will only
permit the use of method (2), which requires `staging_volume` to be
specified when establishing the connection, or directly to
[`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html).

When `field.types` is supplied, volume-based writes create the declared
schema before inserting the staged data. For example,
`field.types = c(id = "BIGINT", amount = "DECIMAL(12, 2)", code = "VARCHAR(10)")`
sets those column types; unspecified columns use
[`dbDataType()`](https://dbi.r-dbi.org/reference/dbDataType.html), as in
standard writes. Databricks converts incoming values and enforces the
declared limits. Appends insert into the existing schema, including when
the data frame’s column order differs. Without overrides, table creation
infers types from Parquet.

With `overwrite = TRUE`, an existing table is replaced only after the
incoming rows can be loaded. Inferred schemas use a single
`CREATE OR REPLACE TABLE AS SELECT` statement. For explicit
`field.types`, brickster first loads a uniquely named managed table in
the destination schema. It uses `DEEP CLONE` to replace the destination
and preserve constraints such as `VARCHAR(10)`. This requires permission
to create a table in that schema, support for deep clones and temporary
storage for a second copy. The staging table inherits the schema’s
access rules. Brickster tries to remove it on success and failure and
warns with its name if cleanup fails.

For a new table created with `overwrite = FALSE`, schema creation and
insertion can use separate statements. A failed insert can leave that
new table empty.

Ensure that `staging_volume` is a valid Volume path and you have
permission to write files.

``` r

# small data (150 rows)
# replaces the table from inline values in one statement
dbWriteTable(
  conn = con,
  name = Id(catalog = "<catalog>", schema = "<schema>", table = "<table>"),
  value = iris,
  overwrite = TRUE
)

# bigger data (4 million rows)
# writes parquet files to volume then CTAS
iris_big <- sample_n(iris, replace = TRUE, size = 4000000)

dbWriteTable(
  conn = con,
  name = Id(catalog = "<catalog>", schema = "<schema>", table = "<table>"),
  value = iris_big,
  overwrite = TRUE,
  staging_volume = "/Volumes/<catalog>/<schema>/<volume>/...", # or inherited from connection
  show_progress = TRUE
)
```

### Writing nested columns

Inline writes keep each input row together. A multi-column matrix
becomes one `ARRAY` per row. A data frame column or a list of named
records becomes a `STRUCT`. A list of data frames becomes an `ARRAY` of
`STRUCT` values.

``` r

orders <- data.frame(id = 1:3)
orders$items <- list(c(3L, 5L), integer(), NULL)
orders$delivery <- data.frame(days = 1:3, tracked = c(TRUE, FALSE, TRUE))
dbWriteTable(con, "orders", orders)
```

The three `items` values are an array with two elements, an empty array
and SQL `NULL`. A list containing only scalar values still stores
strings. To create single-element arrays in that case, set
`field.types = c(items = "ARRAY<INT>")`. Lists of raw vectors remain
`BINARY`. The elements of an array must have compatible types.

On append, brickster uses the destination schema to identify
single-element arrays and puts struct fields in the destination’s order.
A missing field becomes `NULL`. An unknown field stops the write.

## `{dbplyr}` Backend

### Reading Data

As in the [DBI](https://dbi.r-dbi.org) backend tables can be referenced
either via [`Id()`](https://dbi.r-dbi.org/reference/Id.html),
[`I()`](https://rdrr.io/r/base/AsIs.html), or using the name as-is in
[`tbl()`](https://dplyr.tidyverse.org/reference/tbl.html):

``` r

# Connect to existing tables
tbl(con, "samples.nyctaxi.trips")
tbl(con, I("samples.nyctaxi.trips"))
tbl(con, Id("samples", "nyctaxi", "trips"))
tbl(con, in_catalog("samples", "nyctaxi", "trips"))
```

Chain dplyr operations - they execute remotely on Databricks:

``` r

# Filter and select (translated to SQL)
long_trips <- tbl(con, "samples.nyctaxi.trips") |>
  filter(trip_distance > 10) |>
  select(
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    trip_distance,
    fare_amount
  )

# View the generated SQL (without executing)
show_query(long_trips)

# Execute and collect results
long_trips |> collect()
```

As a general reminder, call
[`collect()`](https://dplyr.tidyverse.org/reference/compute.html) at the
latest point possible in your analysis to take reduce the required
computation locally.

``` r

# Customer summary statistics
trips_summary <- tbl(con, "samples.nyctaxi.trips") |>
  group_by(pickup_zip) %>%
  summarise(
    trip_count = n(),
    total_fare_amount = sum(fare_amount, na.rm = TRUE),
    total_trip_distance = sum(trip_distance, na.rm = TRUE),
    avg_fare_amount = mean(fare_amount, na.rm = TRUE)
  ) |>
  arrange(desc(avg_fare_amount))

# Execute to get the 20 most expensive pickip zip codes with more than 30 trips
top_zipz <- trips_summary |>
  filter(trip_count > 20) |>
  head(20) |>
  collect()
```

## Writing Data

Each SQL request starts a separate session, even when you reuse `con`.
Use `temporary = FALSE` with
[`copy_to()`](https://dplyr.tidyverse.org/reference/copy_to.html) so
later calls can access the table. This creates a persistent table that
remains until you drop it.

``` r

iris_remote <- copy_to(
  con,
  iris,
  "iris_table",
  temporary = FALSE,
  overwrite = TRUE
)
```

## Temporary tables

Databricks SQL supports [session-scoped temporary
tables](https://docs.databricks.com/aws/en/tables/temporary-tables). A
temporary table or view created with
[`dbExecute()`](https://dbi.r-dbi.org/reference/dbExecute.html) is
unavailable to the next
[`dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html) call.
For this reason,
[`dbCreateTable()`](https://dbi.r-dbi.org/reference/dbCreateTable.html)
and
[`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
reject `temporary = TRUE`.

To use a temporary table, submit the whole script in one call. The final
`SELECT` returns the result to R.

``` r

DBI::dbGetQuery(con, "
  BEGIN
    CREATE TEMP TABLE daily_counts AS
      SELECT day, count(*) AS n
      FROM VALUES (1), (1), (2) AS visits(day)
      GROUP BY day;
    SELECT day, n FROM daily_counts ORDER BY day;
  END
")
```

## Connection Management

There is no persistent warehouse session to close.
[`dbDisconnect()`](https://dbi.r-dbi.org/reference/dbDisconnect.html)
returns `TRUE` invisibly and leaves the warehouse and persistent tables
unchanged.

## `{WebR}` Support

`{bricksters}` core dependencies are all
[`{WebR}`](https://docs.r-wasm.org/webr/latest/) compatible. The backend
uses [nanoarrow](https://arrow.apache.org/nanoarrow/latest/r/) as a
fallback when [arrow](https://github.com/apache/arrow/) is unavailable
(currently [arrow](https://github.com/apache/arrow/) is a `Suggests`).

It’s recommended to always have
[arrow](https://github.com/apache/arrow/) installed to improve the
performance of data loading.

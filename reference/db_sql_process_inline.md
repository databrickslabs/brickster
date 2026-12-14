# Process Inline SQL Query Results

Internal helper that processes inline JSON_ARRAY results from a
completed query. Used for metadata queries and small result sets.

## Usage

``` r
db_sql_process_inline(rows, manifest)
```

## Arguments

- rows:

  Rows from the inline query response

- manifest:

  Query result manifest containing schema information

## Value

tibble with query results

# Read one INLINE result chunk

Read one INLINE result chunk

## Usage

``` r
db_sql_fetch_inline(resp, index, fetch_timeout, host, token)
```

## Arguments

- resp:

  Query status response from SQL execution

- index:

  Zero-based chunk index.

- fetch_timeout:

  Integer, timeout in seconds for downloading each result chunk

- host:

  Databricks host

- token:

  Databricks token

## Value

A list of rows containing text or SQL nulls.

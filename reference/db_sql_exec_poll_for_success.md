# Poll a Query Until Successful

Poll a Query Until Successful

## Usage

``` r
db_sql_exec_poll_for_success(
  statement_id,
  interval = 1,
  show_progress = TRUE,
  host = db_host(),
  token = db_token(),
  resp = NULL,
  deadline = Inf
)
```

## Arguments

- statement_id:

  String, query execution `statement_id`

- interval:

  Maximum seconds between checks. The first delay is at most 0.1 seconds
  and doubles after each pending response until it reaches this limit.

- show_progress:

  If `TRUE`, show progress updates during polling (default: `TRUE`)

- host:

  Databricks workspace URL, defaults to calling
  [`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md).

- token:

  Databricks workspace token, defaults to calling
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md).

- resp:

  Optional initial response from
  [`db_sql_exec_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_query.md).

- deadline:

  Elapsed time after which to stop requesting status updates.

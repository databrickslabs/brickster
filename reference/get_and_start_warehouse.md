# Get and Start Warehouse

Get and Start Warehouse

## Usage

``` r
get_and_start_warehouse(
  id,
  polling_interval = 5,
  host = db_host(),
  token = db_token(),
  poll_timeout = 1200
)
```

## Arguments

- id:

  ID of the SQL warehouse.

- polling_interval:

  Non-negative number of seconds between status checks.

- host:

  Databricks workspace URL, defaults to calling
  [`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md).

- token:

  Databricks workspace token, defaults to calling
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md).

- poll_timeout:

  Maximum number of seconds to spend polling. Defaults to 1,200 seconds
  (20 minutes). Use `Inf` to wait indefinitely. The timeout does not
  interrupt an HTTP request in progress or cancel remote work.

## Value

The running warehouse returned by
[`db_sql_warehouse_get()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_get.md).

## Details

Starts a stopped warehouse once. If startup has already begun, waits for
it to finish. A warehouse that stops during startup raises an error.

## See also

[`db_sql_warehouse_get()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_get.md)
and
[`db_sql_warehouse_start()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_start.md).

Other Warehouse API:
[`db_sql_global_warehouse_get()`](https://databrickslabs.github.io/brickster/reference/db_sql_global_warehouse_get.md),
[`db_sql_warehouse_create()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_create.md),
[`db_sql_warehouse_delete()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_delete.md),
[`db_sql_warehouse_edit()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_edit.md),
[`db_sql_warehouse_get()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_get.md),
[`db_sql_warehouse_list()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_list.md),
[`db_sql_warehouse_start()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_start.md),
[`db_sql_warehouse_stop()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_stop.md)

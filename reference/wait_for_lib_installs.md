# Wait for Libraries to Install on Databricks Cluster

Wait for Libraries to Install on Databricks Cluster

## Usage

``` r
wait_for_lib_installs(
  cluster_id,
  polling_interval = 5,
  allow_failures = FALSE,
  host = db_host(),
  token = db_token(),
  poll_timeout = 1200
)
```

## Arguments

- cluster_id:

  Unique identifier of a Databricks cluster.

- polling_interval:

  Non-negative number of seconds between status checks.

- allow_failures:

  If `TRUE`, wait for remaining installations and warn about failures.
  By default, a failed installation raises an error immediately.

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

`NULL` when no installations are in progress.

## Details

Waits while any library is pending, resolving or installing.

## See also

[`db_libs_cluster_status()`](https://databrickslabs.github.io/brickster/reference/db_libs_cluster_status.md)

Other Libraries API:
[`db_libs_all_cluster_statuses()`](https://databrickslabs.github.io/brickster/reference/db_libs_all_cluster_statuses.md),
[`db_libs_cluster_status()`](https://databrickslabs.github.io/brickster/reference/db_libs_cluster_status.md),
[`db_libs_install()`](https://databrickslabs.github.io/brickster/reference/db_libs_install.md),
[`db_libs_uninstall()`](https://databrickslabs.github.io/brickster/reference/db_libs_uninstall.md)

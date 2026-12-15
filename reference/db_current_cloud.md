# Detect the Current Workspace's Cloud

Detect the Current Workspace's Cloud

## Usage

``` r
db_current_cloud(host = db_host(), token = db_token(), perform_request = TRUE)
```

## Arguments

- host:

  Databricks workspace URL, defaults to calling
  [`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md).

- token:

  Databricks workspace token, defaults to calling
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md).

- perform_request:

  If `TRUE` (default) the request is performed, if `FALSE` the httr2
  request is returned *without* being performed.

## Value

If `perform_request = TRUE`, one of `"aws"`, `"gcp"` or `"azure"`.
Otherwise an `httr2_request` for the node types used to detect the
cloud.

## See also

Other Databricks Authentication Helpers:
[`db_current_user()`](https://databrickslabs.github.io/brickster/reference/db_current_user.md),
[`db_current_workspace_id()`](https://databrickslabs.github.io/brickster/reference/db_current_workspace_id.md),
[`db_host()`](https://databrickslabs.github.io/brickster/reference/db_host.md),
[`db_read_netrc()`](https://databrickslabs.github.io/brickster/reference/db_read_netrc.md),
[`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md),
[`db_wsid()`](https://databrickslabs.github.io/brickster/reference/db_wsid.md)

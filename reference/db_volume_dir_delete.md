# Volume FileSystem Delete Directory

Volume FileSystem Delete Directory

## Usage

``` r
db_volume_dir_delete(
  path,
  recursive = FALSE,
  verbose = FALSE,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
)
```

## Arguments

- path:

  Absolute path in a Unity Catalog volume, starting with `/Volumes/`.

- recursive:

  If `TRUE`, recursively delete directory contents (default: `FALSE`)
  after listing every page of each directory. Listing failures stop
  traversal before deleting that directory's contents. A failed child
  deletion stops traversal before the parent is deleted. Earlier
  deletions are not rolled back.

- verbose:

  If `TRUE`, announce each file/directory deletion (default: `FALSE`)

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

If `perform_request = TRUE`, returns `TRUE` for HTTP 204 or `FALSE` for
a different successful response. HTTP errors and failed child deletions
stop the operation. If `FALSE`, returns an `httr2_request` to delete
only the directory itself. Directory contents are not listed or deleted,
even when `recursive = TRUE`.

## See also

Other Volumes FileSystem API:
[`db_volume_delete()`](https://databrickslabs.github.io/brickster/reference/db_volume_delete.md),
[`db_volume_dir_create()`](https://databrickslabs.github.io/brickster/reference/db_volume_dir_create.md),
[`db_volume_dir_exists()`](https://databrickslabs.github.io/brickster/reference/db_volume_dir_exists.md),
[`db_volume_download_dir()`](https://databrickslabs.github.io/brickster/reference/db_volume_download_dir.md),
[`db_volume_file_exists()`](https://databrickslabs.github.io/brickster/reference/db_volume_file_exists.md),
[`db_volume_list()`](https://databrickslabs.github.io/brickster/reference/db_volume_list.md),
[`db_volume_read()`](https://databrickslabs.github.io/brickster/reference/db_volume_read.md),
[`db_volume_upload_dir()`](https://databrickslabs.github.io/brickster/reference/db_volume_upload_dir.md),
[`db_volume_write()`](https://databrickslabs.github.io/brickster/reference/db_volume_write.md)

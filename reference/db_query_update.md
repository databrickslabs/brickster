# Update a SQL Query

Supply at least one query field. Omitted fields keep their existing
values. `auto_resolve_display_name` controls conflict resolution and
cannot be updated on its own.

## Usage

``` r
db_query_update(
  id,
  warehouse_id = NULL,
  query_text = NULL,
  display_name = NULL,
  description = NULL,
  catalog = NULL,
  schema = NULL,
  parent_path = NULL,
  run_as_mode = NULL,
  apply_auto_limit = NULL,
  auto_resolve_display_name = NULL,
  tags = NULL,
  host = db_host(),
  token = db_token(),
  perform_request = TRUE
)
```

## Arguments

- id:

  Query id

- warehouse_id:

  ID of the SQL warehouse that runs the query.

- query_text:

  Text of the query to be run.

- display_name:

  Display name of the query that appears in list views, widget headings,
  and on the query page.

- description:

  General description that conveys additional information about this
  query such as usage notes.

- catalog:

  Name of the catalog where this query will be executed.

- schema:

  Name of the schema where this query will be executed.

- parent_path:

  Workspace path of the workspace folder containing the object.

- run_as_mode:

  Run the query as its `OWNER` or the current `VIEWER`.

- apply_auto_limit:

  Whether to apply a 1000 row limit to the query result.

- auto_resolve_display_name:

  Automatically resolve query display name conflicts. Otherwise, fail
  the request if the query's display name conflicts with an existing
  query's display name.

- tags:

  Named list that describes the warehouse. Databricks tags all warehouse
  resources with these tags.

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

If `perform_request = TRUE`, returns endpoint-specific API output. If
`FALSE`, returns an `httr2_request`.

## See also

Other SQL Queries API:
[`db_query_create()`](https://databrickslabs.github.io/brickster/reference/db_query_create.md),
[`db_query_delete()`](https://databrickslabs.github.io/brickster/reference/db_query_delete.md),
[`db_query_get()`](https://databrickslabs.github.io/brickster/reference/db_query_get.md),
[`db_query_list()`](https://databrickslabs.github.io/brickster/reference/db_query_list.md)

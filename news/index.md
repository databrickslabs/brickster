# Changelog

## brickster (development version)

- dbplyr’s
  [`weighted.mean()`](https://rdrr.io/r/stats/weighted.mean.html) now
  works in
  [`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html) and
  respects the selected window frame.
- [`weighted.mean()`](https://rdrr.io/r/stats/weighted.mean.html) uses
  double precision before multiplication and returns SQL `NULL` when the
  total weight is zero.
- [`dbCreateTable()`](https://dbi.r-dbi.org/reference/dbCreateTable.html)
  and
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  now explain why `temporary = TRUE` fails across requests and how to
  use a temporary table in one
  [`dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html)
  call.
- [`dbListTables()`](https://dbi.r-dbi.org/reference/dbListTables.html)
  quotes catalog and schema names separately, so names containing
  hyphens work.
- [`dbListFields()`](https://dbi.r-dbi.org/reference/dbListFields.html)
  uses the same zero-row inline query for
  [`DBI::Id()`](https://dbi.r-dbi.org/reference/Id.html) as for
  character table names.
- [`db_sql_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_query.md)
  and DBI methods that wait for SQL completion accept `poll_timeout` in
  seconds. The default remains unlimited. A timeout stops local polling
  and reports the statement ID.
- [`db_context_command_run()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run.md)
  requires exactly one of `command` and `command_file`.
- [`db_context_command_run_and_wait()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run_and_wait.md)
  parses Python results with the default or explicit language and waits
  for cancellation to finish.
- [`db_context_command_run_and_wait()`](https://databrickslabs.github.io/brickster/reference/db_context_command_run_and_wait.md)
  accepts `poll_timeout` in seconds. The default remains unlimited.
- [`db_repl()`](https://databrickslabs.github.io/brickster/reference/db_repl.md)
  checks that all display packages can load before starting a cluster.
  Standalone text and error results no longer require those packages.
- [`db_repl()`](https://databrickslabs.github.io/brickster/reference/db_repl.md)
  and `db_context_manager` accept both `python` and `py`. Switch to
  Python with `:python` or `:py`.
- `db_context_manager` uses the selected language by default, sends
  multiline commands together and stops if the cluster is terminating.
- `db_current_cloud(perform_request = FALSE)` returns a request without
  contacting the workspace. Cloud detection skips node types with
  missing instance families.
- Connections pane previews use the selected workspace’s credentials and
  preserve spaces and special characters in object names.
- Warehouse previews open directly without a workspace ID lookup.
- Empty or malformed JSON error responses preserve the HTTP status or
  the server’s response text.
- Recursive
  [`db_volume_dir_delete()`](https://databrickslabs.github.io/brickster/reference/db_volume_dir_delete.md)
  stops on a failed child deletion and reports the original error.
- [`get_and_start_warehouse()`](https://databrickslabs.github.io/brickster/reference/get_and_start_warehouse.md)
  reports failed starts, including a return to `STOPPED` after
  `STARTING`.
- [`get_and_start_warehouse()`](https://databrickslabs.github.io/brickster/reference/get_and_start_warehouse.md),
  [`get_and_start_cluster()`](https://databrickslabs.github.io/brickster/reference/get_and_start_cluster.md)
  and
  [`wait_for_lib_installs()`](https://databrickslabs.github.io/brickster/reference/wait_for_lib_installs.md)
  stop polling after 20 minutes by default. Pass `poll_timeout = Inf` to
  wait indefinitely.
- [`get_and_start_cluster()`](https://databrickslabs.github.io/brickster/reference/get_and_start_cluster.md)
  avoids starting a cluster that is terminating or in an error state.
- [`wait_for_lib_installs()`](https://databrickslabs.github.io/brickster/reference/wait_for_lib_installs.md)
  now waits for pending and resolving libraries as well as active
  installations.
- [`db_query_update()`](https://databrickslabs.github.io/brickster/reference/db_query_update.md)
  accepts `OWNER` and `VIEWER`, includes only supplied fields in the
  update mask, and rejects empty updates.
- [`db_repo_update()`](https://databrickslabs.github.io/brickster/reference/db_repo_update.md)
  requires exactly one non-empty branch or tag and sends only that
  reference.
- [`sql_file_task()`](https://databrickslabs.github.io/brickster/reference/sql_file_task.md)
  leaves the source unset by default so Databricks can select the
  workspace or Git repository.
- [`db_jobs_update()`](https://databrickslabs.github.io/brickster/reference/db_jobs_update.md)
  no longer sends an empty job cluster array when updating unrelated
  settings.
- brickster now requires dbplyr 2.5.1 or later. To upgrade, run
  `install.packages("dbplyr")`.
- dbplyr saves, table analysis and persistent
  [`copy_to()`](https://dplyr.tidyverse.org/reference/copy_to.html)
  calls now agree with DBI on qualified names.
- Generating temporary view names no longer changes R’s random number
  sequence.
- Repeated [`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html)
  calls resume at the next unread row.
  [`dbGetRowCount()`](https://dbi.r-dbi.org/reference/dbGetRowCount.html)
  tracks fetched rows and
  [`dbClearResult()`](https://dbi.r-dbi.org/reference/dbClearResult.html)
  releases buffered data.
- [`dbHasCompleted()`](https://dbi.r-dbi.org/reference/dbHasCompleted.html)
  reports when all rows have been read. Use
  [`db_sql_exec_status()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_status.md)
  to check warehouse execution separately.
- `dbGetQuery(n = ...)` and dbplyr collection limit the rows requested
  from the warehouse.
  [`dbColumnInfo()`](https://dbi.r-dbi.org/reference/dbColumnInfo.html)
  returns metadata without consuming rows.
- Partial [`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html)
  calls reuse unread rows and avoid downloading later Arrow chunks.
- [`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html) refreshes
  an expired first download link after a metadata lookup.
- `INLINE` results use character columns even for empty pages, with
  `NA_character_` for SQL nulls. Use `EXTERNAL_LINKS` for typed columns.
- Empty Arrow results now combine with pages containing nested columns,
  binary data and timestamps without a time zone.
- [`dbSendStatement()`](https://dbi.r-dbi.org/reference/dbSendStatement.html)
  waits for completion and reports SQL errors before returning. Use
  [`dbSendQuery()`](https://dbi.r-dbi.org/reference/dbSendQuery.html)
  for asynchronous queries.
- [`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html) reports
  failed or cancelled queries before downloading results. Pending
  queries poll after 100 ms and back off to one second.
- [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  and
  [`dbAppendTable()`](https://dbi.r-dbi.org/reference/dbAppendTable.html)
  now write arrays and structs inline, preserving nested values within
  each row.
- [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  and
  [`dbAppendTable()`](https://dbi.r-dbi.org/reference/dbAppendTable.html)
  format inline SQL by column in bounded batches, reducing local
  processing time while still sending a single statement for all rows.
- `dbWriteTable(overwrite = TRUE)` protects the original table when
  loading fails. Inferred schemas use one replacement query. Explicit
  `field.types` require a staging table in the destination schema and
  support for `DEEP CLONE`.
- [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  validates `field.types` before staging data and prepares inline values
  before creating a table.
- [`dbAppendTable()`](https://dbi.r-dbi.org/reference/dbAppendTable.html)
  and `dbWriteTable(overwrite = TRUE)` skip redundant existence checks.
- [`dbCreateTable()`](https://dbi.r-dbi.org/reference/dbCreateTable.html)
  preserves field names containing spaces and other non-syntactic
  characters.
- [`dbExistsTable()`](https://dbi.r-dbi.org/reference/dbExistsTable.html)
  now propagates permission errors and timeouts so
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  stops before trying to create a table.
- DBI table methods now quote qualified table names consistently and
  escape embedded backticks.
- Errors for a profile missing from `.databrickscfg` now name the
  profile and no longer wrap the config file path in stray backticks.
- [`email_notifications()`](https://databrickslabs.github.io/brickster/reference/email_notifications.md)
  no longer fails when `on_start`, `on_success`, or `on_failure` is left
  at its `NULL` default.
- [`cluster_autoscale()`](https://databrickslabs.github.io/brickster/reference/cluster_autoscale.md)
  now rejects fractional, non-finite, and multi-value worker counts
  before a cluster request is sent.

## brickster 0.2.16

CRAN release: 2026-11-16

- [`db_volume_file_exists()`](https://databrickslabs.github.io/brickster/reference/db_volume_file_exists.md)
  and
  [`db_volume_dir_exists()`](https://databrickslabs.github.io/brickster/reference/db_volume_dir_exists.md)
  now return `FALSE` for missing paths (HTTP 404), allowing
  volume-backed
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  to report a missing staging directory. Other HTTP errors still
  propagate
  ([\#320](https://github.com/databrickslabs/brickster/issues/320)).
- [`db_sql_exec_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_exec_query.md)
  and
  [`db_sql_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_query.md)
  now accept execution-level `query_tags` as a named list. DBI
  connections can set default tags with `dbConnect(query_tags = ...)`;
  [`dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html),
  [`dbSendQuery()`](https://dbi.r-dbi.org/reference/dbSendQuery.html),
  [`dbExecute()`](https://dbi.r-dbi.org/reference/dbExecute.html), and
  [`dbSendStatement()`](https://dbi.r-dbi.org/reference/dbSendStatement.html)
  can replace them per statement or omit them with `query_tags = NULL`
  ([\#318](https://github.com/databrickslabs/brickster/issues/318)).
- Volume-backed
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  no longer uses the random seed to name staging directories
  ([\#316](https://github.com/databrickslabs/brickster/issues/316),
  [@m-muecke](https://github.com/m-muecke)).

## brickster 0.2.15

CRAN release: 2026-10-09

- The workspace Connections pane identifies managed and foreign Iceberg
  tables as `ICEBERG`, distinguishes Delta tables with Iceberg reads as
  `DELTA (UniForm: Iceberg)`, and shows Iceberg metadata instead of
  Delta protocol versions. Tables without a source format, including
  metric views, no longer fail when opening metadata
  ([\#311](https://github.com/databrickslabs/brickster/issues/311),
  [@zacdav](https://github.com/zacdav)).
- The RStudio connection pane now shows the storage location, last
  commit time, and minimum reader and writer versions of Delta tables
  ([\#304](https://github.com/databrickslabs/brickster/issues/304),
  [@m-muecke](https://github.com/m-muecke)).
- [`db_jobs_repair_run()`](https://databrickslabs.github.io/brickster/reference/db_jobs_repair_run.md)
  now sends `job_parameters` correctly
  ([\#307](https://github.com/databrickslabs/brickster/issues/307),
  [@m-muecke](https://github.com/m-muecke)).
- [`access_control_req_group()`](https://databrickslabs.github.io/brickster/reference/access_control_req_group.md)
  now sends the group as `group_name`, so jobs created with group
  permissions no longer fail with “Principal name not defined”
  ([\#305](https://github.com/databrickslabs/brickster/issues/305),
  [@m-muecke](https://github.com/m-muecke)).
- [`dbListFields()`](https://dbi.r-dbi.org/reference/dbListFields.html)
  no longer returns extra rows for partitioned and clustered tables
  ([\#306](https://github.com/databrickslabs/brickster/issues/306),
  [@m-muecke](https://github.com/m-muecke)).
- Fixed
  [`db_sql_query()`](https://databrickslabs.github.io/brickster/reference/db_sql_query.md),
  [`dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html), and
  [`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html) silently
  returning only the first chunk of `INLINE` results. Additional chunks
  are fetched in order up to the requested row limit
  ([\#303](https://github.com/databrickslabs/brickster/issues/303),
  [@zacdav](https://github.com/zacdav)).
- [`db_list_all_pages()`](https://databrickslabs.github.io/brickster/reference/db_list_all_pages.md)
  collects all records from token-paginated listings, omitting
  pagination metadata automatically. Pass a listing function and its
  arguments, for example
  `db_list_all_pages(db_cluster_list, page_size = 100)`
  ([\#301](https://github.com/databrickslabs/brickster/issues/301),
  [@zacdav-db](https://github.com/zacdav-db)).
- Cluster wrappers now use Clusters API 2.1. **Breaking change:**
  [`db_cluster_list()`](https://databrickslabs.github.io/brickster/reference/db_cluster_list.md)
  and
  [`db_cluster_events()`](https://databrickslabs.github.io/brickster/reference/db_cluster_events.md)
  return full single-page responses, preserving pagination tokens;
  extract `$clusters` or `$events` for records. Both accept `page_size`
  and `page_token`. The Connections pane follows all cluster pages
  ([\#301](https://github.com/databrickslabs/brickster/issues/301),
  [@zacdav-db](https://github.com/zacdav-db)).
- [`db_cluster_events()`](https://databrickslabs.github.io/brickster/reference/db_cluster_events.md)
  deprecates `offset`/`limit` in favor of `page_token`/`page_size` ahead
  of Databricks’ November 30, 2026 migration deadline. Legacy arguments
  default to `NULL`; explicitly supplied values still work with a
  warning but cannot be mixed with token pagination. Obtain tokens from
  preceding responses rather than converting numeric offsets.
  Millisecond timestamps are now preserved without integer overflow
  ([\#301](https://github.com/databrickslabs/brickster/issues/301),
  [@zacdav-db](https://github.com/zacdav-db)).
- [`cumprod()`](https://rdrr.io/r/base/cumsum.html) now uses built-in
  Databricks SQL functions instead of requiring sparklyr’s
  session-registered aggregate. Cumulative products use a row frame and
  propagate `NULL` values to subsequent rows in each group
  ([\#295](https://github.com/databrickslabs/brickster/issues/295),
  [@zacdav-db](https://github.com/zacdav-db)).
- **Breaking change:**
  [`db_jobs_list()`](https://databrickslabs.github.io/brickster/reference/db_jobs_list.md)
  and
  [`db_jobs_runs_list()`](https://databrickslabs.github.io/brickster/reference/db_jobs_runs_list.md)
  now return the full single-page API response, including pagination
  tokens and metadata. Extract `$jobs` or `$runs` to access the records.
  `offset` now defaults to `NULL` to enable token pagination; explicit
  numeric offsets are still forwarded. Use `page_token` from the
  preceding response to fetch another page. Job and run get wrappers
  also accept `page_token` for additional array elements. Use named
  arguments with these four wrappers because their argument order has
  changed
  ([\#282](https://github.com/databrickslabs/brickster/issues/282),
  [@zacdav](https://github.com/zacdav)).
- Fixed the workspace connection pane’s Catalog availability check so
  accessible Unity Catalog resources appear
  ([\#283](https://github.com/databrickslabs/brickster/issues/283),
  [@zacdav](https://github.com/zacdav)).
- The RStudio connection pane now follows all Unity Catalog listing
  pages for catalogs, schemas, tables, volumes, models, functions, and
  model versions, including empty pages with continuation tokens. Volume
  details are fetched by name so volumes beyond the first listing page
  can be inspected.
  [`db_uc_volumes_get()`](https://databrickslabs.github.io/brickster/reference/db_uc_volumes_get.md)
  now sends `include_browse` as a query parameter, and the pane handles
  optional metadata omitted from browse-only responses
  ([\#283](https://github.com/databrickslabs/brickster/issues/283),
  [@zacdav](https://github.com/zacdav)).
- Volume-based
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  now creates the schema requested by `field.types`, including
  `CHAR`/`VARCHAR` length limits. Volume writes and appends use `INSERT`
  to convert staged values to the target column types
  ([\#287](https://github.com/databrickslabs/brickster/issues/287),
  [@zacdav](https://github.com/zacdav)).
- [`db_volume_list()`](https://databrickslabs.github.io/brickster/reference/db_volume_list.md)
  now accepts `page_size` and `page_token`. Directory downloads and
  recursive deletion follow every listing page, preventing files beyond
  the first page from being omitted. Listing failures now stop recursive
  deletion instead of being treated as empty directories
  ([\#281](https://github.com/databrickslabs/brickster/issues/281),
  [@zacdav](https://github.com/zacdav)).
- [`db_volume_upload_dir()`](https://databrickslabs.github.io/brickster/reference/db_volume_upload_dir.md)
  now creates each parent directory only once, avoiding repeated API
  calls for files in the same directory
  ([\#269](https://github.com/databrickslabs/brickster/issues/269),
  [@zacdav-db](https://github.com/zacdav-db)).
- [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  and
  [`dbAppendTable()`](https://dbi.r-dbi.org/reference/dbAppendTable.html)
  now write POSIXct values as epoch microseconds without shifting their
  time zone, using the same microsecond conversion as volume-based
  writes
  ([\#298](https://github.com/databrickslabs/brickster/issues/298),
  [@m-muecke](https://github.com/m-muecke)).
- Standard-path table writes now detect binary columns once per column,
  avoiding quadratic serialization time for lists of raw vectors
  ([\#268](https://github.com/databrickslabs/brickster/issues/268),
  [@zacdav-db](https://github.com/zacdav-db)).
- Volume file requests now encode reserved characters and literal
  percent sequences in paths correctly, preventing `#` and `?` in
  filenames from changing the request target
  ([\#267](https://github.com/databrickslabs/brickster/issues/267),
  [@zacdav-db](https://github.com/zacdav-db)).
- [`db_volume_dir_delete()`](https://databrickslabs.github.io/brickster/reference/db_volume_dir_delete.md)
  now respects `perform_request = FALSE` when `recursive = TRUE`,
  returning a directory-delete request without listing or deleting
  contents
  ([\#266](https://github.com/databrickslabs/brickster/issues/266),
  [@zacdav-db](https://github.com/zacdav-db)).
- [`db_cluster_create()`](https://databrickslabs.github.io/brickster/reference/db_cluster_create.md)
  and
  [`db_cluster_edit()`](https://databrickslabs.github.io/brickster/reference/db_cluster_edit.md)
  no longer ignore `log_conf`
  ([\#299](https://github.com/databrickslabs/brickster/issues/299),
  [@m-muecke](https://github.com/m-muecke)).
- [`db_vs_indexes_upsert_data()`](https://databrickslabs.github.io/brickster/reference/db_vs_indexes_upsert_data.md)
  no longer rounds numbers to four decimal places
  ([\#308](https://github.com/databrickslabs/brickster/issues/308),
  [@m-muecke](https://github.com/m-muecke)).
- Volume-backed
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  and
  [`dbAppendTable()`](https://dbi.r-dbi.org/reference/dbAppendTable.html)
  avoid an extra staging-directory creation request before uploading
  files
  ([\#309](https://github.com/databrickslabs/brickster/issues/309),
  [@m-muecke](https://github.com/m-muecke)).
- Databricks CLI authentication now limits token retrieval to 60 seconds
  instead of waiting up to 60,000 seconds
  ([\#296](https://github.com/databrickslabs/brickster/issues/296),
  [@m-muecke](https://github.com/m-muecke)).

## brickster 0.2.14

CRAN release: 2026-07-24

- Fixed OAuth U2M and M2M authentication across multiple Databricks
  workspaces in one R session by isolating OAuth clients and cached
  tokens per workspace
  ([\#256](https://github.com/databrickslabs/brickster/issues/256),
  [@zacdav-db](https://github.com/zacdav-db))
- OAuth tokens are now refreshed 40 seconds before expiry, avoiding
  Databricks API rejections during the final 30 seconds of a token’s
  lifetime; this requires [httr2](https://httr2.r-lib.org) 1.3.0 or
  later
  ([\#258](https://github.com/databrickslabs/brickster/issues/258),
  [@zacdav-db](https://github.com/zacdav-db))
- Added `databricks-cli` authentication support for profiles created by
  `databricks auth login`;
  [brickster](https://github.com/databrickslabs/brickster) obtains
  tokens through `databricks auth token`, caches only the short-lived
  access token in memory, and leaves durable credentials and refresh to
  the CLI
  ([\#258](https://github.com/databrickslabs/brickster/issues/258),
  [@zacdav-db](https://github.com/zacdav-db))
- Authentication mode overrides now come from `auth_type` in the
  selected `.databrickscfg` profile; replace `DATABRICKS_AUTH_TYPE` with
  the profile field. Environment-only authentication continues to infer
  the mode from available credentials
  ([\#258](https://github.com/databrickslabs/brickster/issues/258),
  [@zacdav-db](https://github.com/zacdav-db))
- Fixed
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  and
  [`dbAppendTable()`](https://dbi.r-dbi.org/reference/dbAppendTable.html)
  standard-path writes for binary columns, which now use Databricks
  `BINARY` types and `X'...'` literals when no staging volume is
  configured
  ([\#246](https://github.com/databrickslabs/brickster/issues/246),
  [@zacdav-db](https://github.com/zacdav-db))
- [`dbConnect()`](https://dbi.r-dbi.org/reference/dbConnect.html) now
  preserves Databricks API error details when its validation query fails
  ([\#247](https://github.com/databrickslabs/brickster/issues/247),
  [@zacdav](https://github.com/zacdav))
- [`db_perform_request()`](https://databrickslabs.github.io/brickster/reference/db_perform_request.md)
  and
  [`db_perform_response()`](https://databrickslabs.github.io/brickster/reference/db_perform_response.md)
  now preserve useful error messages when Databricks returns non-JSON
  error bodies such as empty, plain-text, or HTML responses
  ([\#247](https://github.com/databrickslabs/brickster/issues/247),
  [@zacdav](https://github.com/zacdav))
- Fixed
  [`git_source()`](https://databrickslabs.github.io/brickster/reference/git_source.md)
  erroring when `type` was left at its default
  ([\#225](https://github.com/databrickslabs/brickster/issues/225),
  [@m-muecke](https://github.com/m-muecke))
- Fixed Unity Catalog volume file requests so `db_volume_*` paths
  containing spaces are encoded correctly
  ([\#233](https://github.com/databrickslabs/brickster/issues/233),
  [@zacdav-db](https://github.com/zacdav-db))
- [`db_cluster_events()`](https://databrickslabs.github.io/brickster/reference/db_cluster_events.md)
  now forwards the `event_types` argument to the API, which was
  previously ignored
  ([\#236](https://github.com/databrickslabs/brickster/issues/236),
  [@m-muecke](https://github.com/m-muecke))
- [`db_sql_warehouse_create()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_create.md)
  and
  [`db_sql_warehouse_edit()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_edit.md)
  now forward the `tags` argument to the API, which was previously
  ignored
  ([\#240](https://github.com/databrickslabs/brickster/issues/240),
  [@m-muecke](https://github.com/m-muecke))
- Unity Catalog list helpers now preserve `next_page_token` metadata in
  list responses for catalogs, schemas, tables, and volumes; their list
  arguments are sent as documented query parameters
  ([\#244](https://github.com/databrickslabs/brickster/issues/244),
  [@zacdav-db](https://github.com/zacdav-db))
- [`db_uc_volumes_list()`](https://databrickslabs.github.io/brickster/reference/db_uc_volumes_list.md)
  now forwards the `max_results`, `include_browse`, and `page_token`
  arguments to the API, which were previously ignored
  ([\#228](https://github.com/databrickslabs/brickster/issues/228),
  [@m-muecke](https://github.com/m-muecke))
- [`db_vs_indexes_query()`](https://databrickslabs.github.io/brickster/reference/db_vs_indexes_query.md)
  now sends the `score_threshold` argument to the API, which was
  previously ignored
  ([\#235](https://github.com/databrickslabs/brickster/issues/235),
  [@m-muecke](https://github.com/m-muecke))
- Added `show_progress` to
  [`dbConnect()`](https://dbi.r-dbi.org/reference/dbConnect.html) for
  the DBI backend;
  [`dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html),
  [`dbFetch()`](https://dbi.r-dbi.org/reference/dbFetch.html),
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html),
  and dbplyr
  [`collect()`](https://dplyr.tidyverse.org/reference/compute.html) now
  use the connection default while preserving per-call `show_progress`
  overrides
  ([\#223](https://github.com/databrickslabs/brickster/issues/223),
  [@zacdav-db](https://github.com/zacdav-db))

## brickster 0.2.13

CRAN release: 2026-05-20

- Enabled
  [`db_request()`](https://databrickslabs.github.io/brickster/reference/db_request.md)
  retries for transient low-level HTTP request failures, improving
  resilience to intermittent curl/HTTP2 framing errors
  ([\#215](https://github.com/databrickslabs/brickster/issues/215))
- Added a DBI connection-level `disposition` setting so
  [`dbSendQuery()`](https://dbi.r-dbi.org/reference/dbSendQuery.html)
  and default
  [`dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html)
  calls can use `INLINE` results when direct cloud-storage downloads are
  blocked
  ([\#205](https://github.com/databrickslabs/brickster/issues/205))
- Added Azure AD service principal OAuth M2M support (`ARM_CLIENT_ID`,
  `ARM_CLIENT_SECRET`, `ARM_TENANT_ID`) with optional
  `DATABRICKS_AUTH_TYPE` override (`oauth-m2m`, `azure-client-secret`,
  `oauth-u2m`); default auth resolution now prefers Azure M2M over U2M
  when ARM credentials are present
  ([\#185](https://github.com/databrickslabs/brickster/issues/185))
- Marked DBFS REST wrappers (`db_dbfs_*`) as deprecated and moved them
  to internal-only, guiding users towards using volumes (`db_volume_*`)
- Added
  [`db_volume_download_dir()`](https://databrickslabs.github.io/brickster/reference/db_volume_download_dir.md)
  for parallel directory downloads from Unity Catalog volumes to local
  directories
- Renamed `preserve_structure` to `recursive` in
  [`db_volume_upload_dir()`](https://databrickslabs.github.io/brickster/reference/db_volume_upload_dir.md)
  and
  [`db_volume_download_dir()`](https://databrickslabs.github.io/brickster/reference/db_volume_download_dir.md)
  for consistent directory traversal semantics
- Added a new vignette for working with volumes
- Added compact, colorized [cli](https://cli.r-lib.org) S3 print methods
  for
  [`db_cluster_get()`](https://databrickslabs.github.io/brickster/reference/db_cluster_get.md)/[`db_cluster_list()`](https://databrickslabs.github.io/brickster/reference/db_cluster_list.md),
  [`db_sql_warehouse_get()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_get.md)/[`db_sql_warehouse_list()`](https://databrickslabs.github.io/brickster/reference/db_sql_warehouse_list.md),
  and
  [`db_jobs_get()`](https://databrickslabs.github.io/brickster/reference/db_jobs_get.md)/[`db_jobs_list()`](https://databrickslabs.github.io/brickster/reference/db_jobs_list.md)
  that preserve nested list structures while improving at-a-glance
  summaries
- Standardized DBI write progress argument naming:
  [`dbWriteTable()`](https://dbi.r-dbi.org/reference/dbWriteTable.html)
  and internal
  [`db_write_table_volume()`](https://databrickslabs.github.io/brickster/reference/db_write_table_volume.md)
  now use `show_progress`
  ([\#201](https://github.com/databrickslabs/brickster/issues/201))

## brickster 0.2.12

CRAN release: 2026-02-04

- Fixed `dbplyr::compute` interaction for DBI backend
  ([\#184](https://github.com/databrickslabs/brickster/issues/184))
- Added OAuth M2M support for workspace-level service principal
  authentication
  ([\#173](https://github.com/databrickslabs/brickster/issues/173),
  [\#103](https://github.com/databrickslabs/brickster/issues/103))
- DBI connections accept `http_path` as an alternative to `warehouse_id`
  and extract the warehouse ID from `/sql/1.0/warehouses/<id>`.
- Added RStudio/Positron Connections Pane support for the DBI backend.
- Added DBI helpers for
  [`dbCreateTable()`](https://dbi.r-dbi.org/reference/dbCreateTable.html),
  [`dbReadTable()`](https://dbi.r-dbi.org/reference/dbReadTable.html),
  and
  [`dbRemoveTable()`](https://dbi.r-dbi.org/reference/dbRemoveTable.html)
  with `Id`/`AsIs` support, plus offline tests for DBI table helpers.
- Optimized SQL result fetching for single-chunk external links by using
  the inline link from the initial response when available.
- Increment version of testthat required (\>= 3.3.0)

## brickster 0.2.11

CRAN release: 2025-12-13

- Added Lakebase workspace database helpers (`db_lakebase_*`) including
  credential generation, instance listing, instance lookup by name or
  UID, and catalog retrieval
  ([\#113](https://github.com/databrickslabs/brickster/issues/113))
- Moving all filesystem related calls to {fs}
  ([\#140](https://github.com/databrickslabs/brickster/issues/140))
- The DBI backend now always respects a staging volume when specified,
  even for small data
  ([\#143](https://github.com/databrickslabs/brickster/issues/143))
- `schemaEvolutionMode` is now always `none` when writing to tables with
  DBI backend and staging volumes
  ([\#147](https://github.com/databrickslabs/brickster/issues/147))

## brickster 0.2.10

- Increment version of httr2 required (\>= 1.1.1)
- DBI connections expose `max_active_connections` and `fetch_timeout` to
  control result download concurrency and timeouts
- DBI/dbplyr write table methods now make two transactions (create empty
  table –\> insert into) to ensure type correctness
- Allow optional schedules in
  [`db_jobs_reset()`](https://databrickslabs.github.io/brickster/reference/db_jobs_reset.md)
  and propagate parameters in reset/update requests.
- DBI/dbplyr inline writes now preserve single quotes in character
  columns via explicit escaping
  ([\#130](https://github.com/databrickslabs/brickster/issues/130))

## brickster 0.2.9

CRAN release: 2025-09-04

- Added DBI + dbplyr backend support:
  [`DatabricksSQL()`](https://databrickslabs.github.io/brickster/reference/DatabricksSQL.md)
  driver for standard DBI operations
- Increase support for job level parameters
- Added `db_jobs_repair_run`

## brickster 0.2.8

CRAN release: 2025-06-06

- Added SQL Queries API coverage
- Updated Jobs to 2.2
- Added additional tasks for jobs: `for_each_task`, `condition_task`,
  `sql_query_task`, `sql_file_task`, `run_job_task`
- Removing the Python SQL connector as `db_sql_query` supersedes it.
- Added `db_sql_query` to simplify execution of SQL
- Adjusted `db_repl` to handle mulit-line expressions (R only)
- Removed RStudio Addins to send lines/selection/files to console
- Moved arrow to Suggests

## brickster 0.2.7

CRAN release: 2025-05-06

- Exporting UC table functions (`db_uc_table*`)
  ([\#72](https://github.com/databrickslabs/brickster/issues/72))
- Adding support for `direct_download` option in
  [`db_workspace_export()`](https://databrickslabs.github.io/brickster/reference/db_workspace_export.md)
- Exporting UC Catalog/Schema get/list functions
  ([\#72](https://github.com/databrickslabs/brickster/issues/72))
- Adding support for UC Volume management
  ([\#72](https://github.com/databrickslabs/brickster/issues/72))
- Fixing command execution context cancel
  ([\#86](https://github.com/databrickslabs/brickster/issues/86),
  [\#87](https://github.com/databrickslabs/brickster/issues/87))
- Adding stricter version requirements for {httr2}
  ([\#81](https://github.com/databrickslabs/brickster/issues/81),
  [\#63](https://github.com/databrickslabs/brickster/issues/63))

## brickster 0.2.6

CRAN release: 2025-01-21

- Fixing
  [`db_volume_delete()`](https://databrickslabs.github.io/brickster/reference/db_volume_delete.md)
  function
  ([\#73](https://github.com/databrickslabs/brickster/issues/73),
  [@vladimirobucina](https://github.com/vladimirobucina))
- Adjustments to ensure {httr2} changes don’t break things
  ([\#75](https://github.com/databrickslabs/brickster/issues/75),
  [@hadley](https://github.com/hadley))

## brickster 0.2.5

CRAN release: 2024-11-13

- Adding
  [`db_repl()`](https://databrickslabs.github.io/brickster/reference/db_repl.md)
  a remote REPL to a Databricks cluster
  ([\#53](https://github.com/databrickslabs/brickster/issues/53))
- Removing defunct RStudio add-in for browsing Databricks compute
- Changes to DESCRIPTION file in preperation for CRAN
  ([\#64](https://github.com/databrickslabs/brickster/issues/64))
- Removal of `notebook_use_posit_repo()` and
  `notebook_enable_htmlwidgets()` as they are incompatible with CRAN
  ([\#64](https://github.com/databrickslabs/brickster/issues/64))
- Removing kntir engine due to many render edge cases not being solvable
- Adding shortcuts for REPL under addins
- Added `db_context_command_run_and_wait`
- Adjusted tests to use `withr`
  ([\#68](https://github.com/databrickslabs/brickster/issues/68))

## brickster 0.2.4

- [`open_workspace()`](https://databrickslabs.github.io/brickster/reference/open_workspace.md)
  and the rstudio connection pane have been heavily revised to enhance
  browsing unity catalog and also remove DBFS and WSFS browsing
  ([\#52](https://github.com/databrickslabs/brickster/issues/52))

## brickster 0.2.3

- Adding NEWS.md
- Renamed `set_lib_path` to `add_lib_path` and added the `after`
  parameter
- Adding OAuth U2M support (workspace level), considered the default
  when `DATABRICKS_TOKEN` isn’t specified (e.g
  [`db_token()`](https://databrickslabs.github.io/brickster/reference/db_token.md)
  returns `NULL`)
- Updating authentication vignette to include information on OAuth
- Updating README.md to include quick start and clearer information
- Adding vector search index functions

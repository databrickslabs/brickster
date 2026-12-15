test_that("Queries API - don't perform", {
  withr::local_envvar(c(
    "DATABRICKS_HOST" = "http://mock_host",
    "DATABRICKS_TOKEN" = "mock_token"
  ))

  resp_list <- db_query_list(perform_request = FALSE)
  expect_s3_class(resp_list, "httr2_request")

  resp_get <- db_query_get(id = "some_id", perform_request = FALSE)
  expect_s3_class(resp_get, "httr2_request")

  resp_delete <- db_query_delete(id = "some_id", perform_request = FALSE)
  expect_s3_class(resp_delete, "httr2_request")

  resp_create <- db_query_create(
    warehouse_id = "some_id",
    query_text = "select 1",
    display_name = "some_name",
    perform_request = FALSE
  )
  expect_s3_class(resp_create, "httr2_request")

  resp_update <- db_query_update(
    id = "some_id",
    query_text = "select 2",
    perform_request = FALSE
  )
  expect_s3_class(resp_update, "httr2_request")
})

test_that("saved query updates only include the requested fields", {
  update <- function(...) {
    db_query_update("id", ..., host = "mock.test", token = "token", perform_request = FALSE)
  }
  purrr::walk(c("OWNER", "VIEWER"), function(mode) {
    req <- update(run_as_mode = mode)
    expect_s3_class(req, "httr2_request")
    expect_identical(req$body$data$query, list(run_as_mode = mode))
    expect_identical(req$body$data$update_mask, "run_as_mode")
  })

  req <- update(apply_auto_limit = FALSE, tags = list(), auto_resolve_display_name = TRUE)
  expect_identical(req$body$data$query, list(apply_auto_limit = FALSE, tags = list()))
  expect_identical(req$body$data$update_mask, "apply_auto_limit,tags")
  expect_true(req$body$data$auto_resolve_display_name)
  expect_error(update(run_as_mode = "INVALID"), "OWNER")
  expect_error(update(), "at least one query field")
  expect_error(update(auto_resolve_display_name = TRUE), "at least one query field")
})

skip_on_cran()
skip_unless_authenticated()
skip_unless_aws_workspace()

test_that("saved queries can be updated and moved to the trash", {
  warehouse_id <- local_test_warehouse()
  name <- fs::path_file(fs::file_temp(pattern = "brickster_query_"))
  expect_no_error(db_query_list())
  query <- db_query_create(
    warehouse_id = warehouse_id, query_text = "SELECT 1", display_name = name
  )
  state <- new.env(parent = emptyenv())
  state$deleted <- FALSE
  withr::defer(if (!state$deleted) db_query_delete(id = query$id))

  updated <- db_query_update(
    id = query$id, query_text = "SELECT 2", display_name = paste0(name, "_updated")
  )
  expect_identical(updated$id, query$id)
  expect_identical(updated$query_text, "SELECT 2")
  deleted <- db_query_delete(id = query$id)
  state$deleted <- TRUE
  expect_length(deleted, 0L)
  expect_identical(db_query_get(id = query$id)$lifecycle_state, "TRASHED")
})

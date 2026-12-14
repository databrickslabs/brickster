test_that("Repos API - don't perform", {
  withr::local_envvar(c(
    "DATABRICKS_HOST" = "http://mock_host",
    "DATABRICKS_TOKEN" = "mock_token"
  ))

  resp_get_all <- db_repo_get_all("/", perform_request = FALSE)
  expect_s3_class(resp_get_all, "httr2_request")

  resp_create <- db_repo_create(
    url = "some_url",
    provider = "some_provider",
    path = "some_path",
    perform_request = FALSE
  )
  expect_s3_class(resp_create, "httr2_request")

  resp_get <- db_repo_get(
    repo_id = "some_id",
    perform_request = FALSE
  )
  expect_s3_class(resp_get, "httr2_request")

  resp_update <- db_repo_update(
    repo_id = "some_id",
    branch = "some_branch",
    perform_request = FALSE
  )
  expect_s3_class(resp_update, "httr2_request")
  expect_identical(resp_update$body$data, list(branch = "some_branch"))

  resp_delete <- db_repo_delete(
    repo_id = "some_id",
    perform_request = FALSE
  )
  expect_s3_class(resp_delete, "httr2_request")
})

test_that("repo updates require one branch or tag", {
  update <- function(...) {
    db_repo_update(123L, ..., host = "mock.test", token = "token", perform_request = FALSE)
  }
  req <- update(tag = "v1")
  expect_s3_class(req, "httr2_request")
  expect_match(req$url, "/api/2.0/repos/123", fixed = TRUE)
  expect_identical(req$body$data, list(tag = "v1"))
  expect_error(update(), "exactly one")
  expect_error(update(branch = "main", tag = "v1"), "exactly one")
  expect_error(update(branch = "  "), "exactly one")
  expect_error(update(tag = NA_character_), "exactly one")
  expect_error(update(branch = c("main", "dev")), "exactly one")
})

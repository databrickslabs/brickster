test_that("Misc Helpers - don't perform", {

  withr::local_envvar(c(
    "DATABRICKS_HOST" = "http://mock_host",
    "DATABRICKS_TOKEN" = "mock_token"
  ))

  resp_wsid <- db_current_workspace_id(perform_request = FALSE)
  expect_s3_class(resp_wsid, "httr2_request")

  resp_user <- db_current_user(perform_request = FALSE)
  expect_s3_class(resp_user, "httr2_request")
  expect_identical(resp_wsid$url, resp_user$url)

  resp_cloud <- db_current_cloud(perform_request = FALSE)
  expect_s3_class(resp_cloud, "httr2_request")
  expect_identical(resp_cloud$method, "GET")
  expect_identical(resp_cloud$url, "https://mock_host/api/2.1/clusters/list-node-types")
})

skip_on_cran()
skip_unless_authenticated()
skip_unless_aws_workspace()

test_that("Misc Helpers", {

  expect_no_error({
    resp_wsid <- db_current_workspace_id()
  })
  expect_type(resp_wsid, "character")

  expect_no_error({
    resp_user <- db_current_user()
  })
  expect_type(resp_user, "list")

  expect_no_error({
    resp_cloud <- db_current_cloud()
  })
  expect_type(resp_cloud, "character")
  expect_identical(resp_cloud, "aws")

})

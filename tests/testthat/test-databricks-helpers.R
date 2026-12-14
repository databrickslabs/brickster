test_that("runtime detection checks the Databricks Runtime version", {
  withr::local_envvar(DATABRICKS_RUNTIME_VERSION = "")
  expect_false(on_databricks())
  withr::local_envvar(DATABRICKS_RUNTIME_VERSION = "14.0")
  expect_true(on_databricks())
})

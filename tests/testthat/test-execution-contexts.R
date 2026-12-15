test_that("Execution Contexts API - don't perform", {

  withr::local_envvar(c(
    "DATABRICKS_HOST" = "http://mock_host",
    "DATABRICKS_TOKEN" = "mock_token"
  ))

  resp_ctx_create <- db_context_create(
    cluster_id = "some_cluster_id",
    language = "python",
    perform_request = FALSE
  )
  expect_s3_class(resp_ctx_create, "httr2_request")

  purrr::walk(c("python", "py", "sql", "scala", "r"), function(language) {
    expected <- if (language == "py") "python" else language
    context <- db_context_create("cluster", language, perform_request = FALSE)
    command <- db_context_command_run(
      "cluster", "context", language, command = "1", perform_request = FALSE
    )
    expect_identical(context$body$data$language, expected)
    expect_identical(command$body$data$language, expected)
  })

  # language must match list
  expect_error({
    db_context_create(
      cluster_id = "some_cluster_id",
      language = "some_language",
      perform_request = FALSE
    )
  })

  resp_ctx_destroy <- db_context_destroy(
    cluster_id = "some_cluster_id",
    context_id = "some_context_id",
    perform_request = FALSE
  )
  expect_s3_class(resp_ctx_destroy, "httr2_request")
  expect_match(resp_ctx_destroy$url, "/contexts/destroy$")

  resp_ctx_status <- db_context_status(
    cluster_id = "some_cluster_id",
    context_id = "some_context_id",
    perform_request = FALSE
  )
  expect_s3_class(resp_ctx_status, "httr2_request")

  resp_ctx_cmd_run <- db_context_command_run(
    cluster_id = "some_cluster_id",
    context_id = "some_context_id",
    language = "python",
    command = "some cmd",
    perform_request = FALSE
  )
  expect_s3_class(resp_ctx_cmd_run, "httr2_request")

  expect_error(
    db_context_command_run("cluster", "context", perform_request = FALSE),
    "exactly one"
  )
  # can't use both command and command_file args
  expect_error({
    db_context_command_run(
      cluster_id = "some_cluster_id",
      context_id = "some_context_id",
      language = "python",
      command = "1+1",
      command_file = "~/some/file/path/cmd.txt",
      perform_request = FALSE
    )
  })

  resp_ctx_cmd_status <- db_context_command_status(
    cluster_id = "some_cluster_id",
    context_id = "some_context_id",
    command_id = "some_cmd_id",
    perform_request = FALSE
  )
  expect_s3_class(resp_ctx_cmd_status, "httr2_request")

  resp_ctx_cmd_cancel <- db_context_command_cancel(
    cluster_id = "some_cluster_id",
    context_id = "some_context_id",
    command_id = "some_cmd_id",
    perform_request = FALSE
  )
  expect_s3_class(resp_ctx_cmd_cancel, "httr2_request")

})

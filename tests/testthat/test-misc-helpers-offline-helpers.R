test_that("cloud detection uses node types even when metadata comes first", {
  local_mocked_bindings(
    db_perform_request = function(req) {
      family <- switch(httr2::url_parse(req$url)$hostname,
        "aws.test" = "EC2 General Purpose",
        "gcp.test" = "GCP Compute",
        "azure.test" = "Standard DSv2"
      )
      list(metadata = "other", node_types = list(list(), list(
        node_instance_type = list(instance_family = family)
      )))
    },
    .package = "brickster"
  )

  purrr::walk(c("aws", "gcp", "azure"), function(cloud) {
    expect_identical(db_current_cloud(paste0(cloud, ".test"), "token"), cloud)
  })
  expect_error(db_current_cloud("unknown.test", "token"), "instance family")
})

test_that("workspace IDs come from the response header when available", {
  local_mocked_bindings(
    db_perform_response = function(req) {
      expect_match(req$url, "/preview/scim/v2/Me$")
      headers <- if (startsWith(req$url, "https://workspace.test/")) {
        list("X-Databricks-Org-Id" = "12345")
      } else {
        list()
      }
      httr2::response(headers = headers)
    },
    .package = "brickster"
  )
  expect_identical(db_current_workspace_id("workspace.test", "token"), "12345")
  expect_null(db_current_workspace_id("missing.test", "token"))
})

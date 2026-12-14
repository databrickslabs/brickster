skip_unless_aws_workspace <- function() {
  if (db_current_cloud() != "aws") {
    skip("Test only runs on Databricks workspaces in AWS")
  }
}


skip_unless_authenticated <- function() {
  authenticated <- tryCatch(
    {
      current_user <- db_current_user()
      TRUE
    },
    error = function(cond) {
      FALSE
    }
  )

  if (!authenticated) {
    skip("Test only runs when connection to a workspace is established")
  }
}

skip_unless_credentials_set <- function() {
  creds_avialable <- tryCatch(
    {
      db_host()
      db_token()
      TRUE
    },
    error = function(cond) {
      FALSE
    }
  )

  if (!creds_avialable) {
    skip("Test only runs when credentials are available")
  }
}

skip_unless_warehouse_available <- function() {
  skip_unless_authenticated()

  warehouse_id <- Sys.getenv("DATABRICKS_WAREHOUSE_ID")
  if (!nzchar(warehouse_id)) {
    skip("Test only runs when DATABRICKS_WAREHOUSE_ID is available")
  }
}

# Only a warehouse created by this test run belongs to the suite.
local_test_warehouse <- function(.env = testthat::teardown_env()) {
  configured <- Sys.getenv("DATABRICKS_WAREHOUSE_ID")
  if (nzchar(configured)) return(configured)
  if (!is.null(.env$brickster_warehouse_id)) return(.env$brickster_warehouse_id)

  warehouse <- tryCatch(
    brickster::db_sql_warehouse_create(
      name = fs::path_file(fs::file_temp(pattern = "brickster_tests_")),
      cluster_size = "2X-Small",
      min_num_clusters = 1,
      max_num_clusters = 1,
      auto_stop_mins = 10,
      enable_serverless_compute = TRUE,
      warehouse_type = "PRO",
      enable_photon = TRUE,
      tags = list(purpose = "brickster_testing")
    ),
    httr2_http_403 = function(e) {
      skip("Set DATABRICKS_WAREHOUSE_ID to run these tests without warehouse creation rights")
    }
  )
  id <- warehouse$id
  stopifnot(rlang::is_string(id), nzchar(id))
  withr::defer(
    brickster::db_sql_warehouse_delete(id),
    envir = .env
  )
  brickster::get_and_start_warehouse(id)
  .env$brickster_warehouse_id <- id
  id
}

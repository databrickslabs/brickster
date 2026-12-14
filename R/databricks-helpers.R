on_databricks <- function() {
  nzchar(Sys.getenv("DATABRICKS_RUNTIME_VERSION"))
}

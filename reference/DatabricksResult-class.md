# DBI Result for Databricks

Use
[`DBI::dbGetRowCount()`](https://dbi.r-dbi.org/reference/dbGetRowCount.html)
and
[`DBI::dbHasCompleted()`](https://dbi.r-dbi.org/reference/dbHasCompleted.html)
for current fetch progress. The `rows_fetched` and `completed` slots
hold the initial values.

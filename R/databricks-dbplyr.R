#' dbplyr Backend for Databricks SQL
#'
#' @description
#' This file implements dbplyr backend support for Databricks SQL warehouses,
#' enabling dplyr syntax to be translated to Databricks SQL.
#'
#' @details
#' `cumprod()` returns cumulative products as doubles and propagates SQL `NULL`
#' values to subsequent rows in the group. Use [dbplyr::window_order()] with a
#' unique ordering (including a tie-breaker where needed) for reproducible results.
#' The translation collects and multiplies each cumulative prefix, so large
#' partitions can be expensive.
#'
#' @importFrom dbplyr sql_table_analyze sql_query_fields
#' @importFrom dbplyr dbplyr_edition sql_query_save db_collect
#' @importFrom dplyr copy_to
#' @name databricks-dbplyr
NULL

# Backend Registration ----------------------------------------------------------

#' Declare dbplyr API version for Databricks connections
#' @param con A DatabricksConnection object
#' @returns The dbplyr edition number (2L)
#' @family dbplyr methods
#' @export
#' @method dbplyr_edition DatabricksConnection
dbplyr_edition.DatabricksConnection <- function(con) {
  2L
}

# SQL Translation Environment ---------------------------------------------------

#' SQL translation environment for Databricks SQL
#' @inheritParams dbplyr_edition.DatabricksConnection
#' @returns A dbplyr SQL variant for scalar, aggregate and window functions.
#' @keywords internal
#' @importFrom dbplyr sql_translation
#' @family dbplyr methods
#' @export
#' @method sql_translation DatabricksConnection
sql_translation.DatabricksConnection <- function(con) {
  spark_sql_translation(con)
}


# Database-Specific SQL Methods -------------------------------------------------

# Before dbplyr 2.5, table descriptors use escape() and tbl() cannot take I().
dbplyr_has_table_paths <- function() {
  "as_table_path" %in% getNamespaceExports("dbplyr")
}

# Resolve dbplyr's own table descriptors before using the DBI table methods.
dbplyr_table_name <- function(con, name) {
  if (inherits(name, c("dbplyr_schema", "dbplyr_catalog", "dbplyr_table_path", "ident_q"))) {
    path <- if (dbplyr_has_table_paths()) {
      as_table_path <- getExportedValue("dbplyr", "as_table_path")
      as_table_path(name, con)
    } else {
      dbplyr::escape(name, con = con)
    }
    return(DBI::SQL(as.character(path)))
  }
  name
}

#' Handle table analysis for Databricks
#' @inheritParams dbplyr_edition.DatabricksConnection
#' @param table Table name to analyze
#' @param ... Additional arguments (ignored)
#' @returns SQL statement for table analysis
#' @family dbplyr methods
#' @export
#' @method sql_table_analyze DatabricksConnection
sql_table_analyze.DatabricksConnection <- function(con, table, ...) {
  target <- db_table_identifier(con, dbplyr_table_name(con, table))
  DBI::SQL(paste("ANALYZE TABLE", target, "COMPUTE STATISTICS"))
}


# Table Operations ---------------------------------------------------------------

#' Generate unique temporary table/view name
#' @param prefix Base name prefix (default: `"dbplyr_temp"`)
#' @returns Unique temporary name
#' @keywords internal
generate_temp_name <- function(prefix = "dbplyr_temp") {
  paste0(
    prefix, "_",
    format(Sys.time(), "%Y%m%d_%H%M%S"), "_",
    fs::path_file(fs::file_temp(pattern = ""))
  )
}


#' Create temporary views and tables in Databricks
#' @inheritParams dbplyr_edition.DatabricksConnection
#' @param sql SQL query to save as table/view
#' @param name Name for the temporary view or table
#' @param temporary Whether the object should be temporary (default: `TRUE`)
#' @param ... Additional arguments (ignored)
#' @returns A SQL string to create the requested table or view.
#' @family dbplyr methods
#' @export
#' @method sql_query_save DatabricksConnection
sql_query_save.DatabricksConnection <- function(
  con,
  sql,
  name,
  temporary = TRUE,
  ...
) {
  # Validate inputs
  if (!DBI::dbIsValid(con)) {
    cli::cli_abort("Connection is not valid")
  }

  if (missing(name) || is.null(name) ||
      (is.character(name) && (!rlang::is_string(name) || !nzchar(trimws(name))))) {
    cli::cli_abort("Table/view name must be provided and non-empty")
  }

  if (missing(sql) || !rlang::is_string(sql) || !nzchar(trimws(sql))) {
    cli::cli_abort("SQL query must be provided and non-empty")
  }

  name <- dbplyr_table_name(con, name)
  if (temporary && is.character(name) && !inherits(name, "SQL") &&
      !startsWith(name, "dbplyr_") && !grepl("^`.*`$", name)) {
    name <- generate_temp_name(name)
  }
  name <- db_table_identifier(con, name)
  object <- if (temporary) "TEMPORARY VIEW" else "TABLE"
  paste0("CREATE OR REPLACE ", object, " ", name, " AS ", as.character(sql))
}

# Query Field Discovery ---------------------------------------------------------

#' Discover fields with a zero-row query
#' @inheritParams dbplyr_edition.DatabricksConnection
#' @param sql SQL query to discover fields for
#' @param ... Additional arguments (ignored)
#' @returns SQL object for field discovery
#' @family dbplyr methods
#' @export
#' @method sql_query_fields DatabricksConnection
sql_query_fields.DatabricksConnection <- function(con, sql, ...) {
  if (inherits(sql, "dbplyr_table_ident")) {
    return(dbplyr::sql(paste("SELECT * FROM", dbplyr::escape(sql, con = con), "LIMIT 0")))
  }
  result <- paste0("SELECT * FROM (", sql, ") LIMIT 0")
  dbplyr::sql(result)
}

#' Copy data frame to Databricks as table or view
#' @param dest A DatabricksConnection object
#' @param df Data frame to copy
#' @param name Name for the table/view
#' @param overwrite Whether to overwrite existing table/view
#' @param temporary Use `FALSE` to create a persistent table. The SQL Statement
#'   Execution API does not support the default `TRUE` for temporary tables.
#' @param ... Additional arguments passed to dbWriteTable
#' @returns dbplyr table reference
#' @family dbplyr methods
#' @export
#' @method copy_to DatabricksConnection
copy_to.DatabricksConnection <- function(
  dest,
  df,
  name = deparse(substitute(df)),
  overwrite = FALSE,
  temporary = TRUE,
  ...
) {
  if (!DBI::dbIsValid(dest)) {
    cli::cli_abort("Connection is not valid")
  }
  if (!is.data.frame(df)) {
    cli::cli_abort("df must be a data frame")
  }
  if (temporary && nrow(df) == 0L) {
    cli::cli_abort("Cannot copy empty data frame")
  }

  name <- dbplyr_table_name(dest, name)
  DBI::dbWriteTable(dest, name, df, overwrite = overwrite, temporary = temporary, ...)
  # Keep the same quoting when dbplyr builds its reference to the new table.
  target <- as.character(db_table_identifier(dest, name))
  if (dbplyr_has_table_paths()) {
    dplyr::tbl(dest, I(target))
  } else {
    dplyr::tbl(dest, dbplyr::ident_q(target), check_from = FALSE)
  }
}

# Slightly modified version of sparklyr/R/dplyr_sql_translation.R (thank you!)
#' @importFrom rlang %||%
spark_sql_translation <- function(con) {
  win_recycled_params <- function(prefix) {
    function(x, y) {
      # Use win_current_frame() once exported form `dbplyr`
      sql_context <- get("sql_context", envir = asNamespace("dbplyr"))
      frame <- sql_context$frame

      dbplyr::win_over(
        dbplyr::build_sql(dbplyr::sql(prefix), "(", x, ",", y, ")"),
        partition = dbplyr::win_current_group(),
        order = if (!is.null(frame)) dbplyr::win_current_order(),
        frame = frame
      )
    }
  }
  sql_if_else <- function(cond, if_true, if_false, if_missing = NULL) {
    dbplyr::build_sql(
      "IF(ISNULL(",
      cond,
      "), ",
      if_missing %||% dbplyr::sql("NULL"),
      ", IF(",
      cond %||% dbplyr::sql("NULL"),
      ", ",
      if_true %||% dbplyr::sql("NULL"),
      ", ",
      if_false %||% dbplyr::sql("NULL"),
      "))"
    )
  }

  weighted_mean_sql <- function(x, w) {
    x <- dbplyr::build_sql(x)
    w <- dbplyr::build_sql(w)
    dbplyr::sql(
      paste(
        "CAST(SUM(IF(ISNULL(",
        w,
        "), 0, ",
        w,
        ") * IF(ISNULL(",
        x,
        "), 0, ",
        x,
        ")) AS DOUBLE)",
        "/",
        "CAST(SUM(IF(ISNULL(",
        w,
        "), 0, ",
        w,
        ") * IF(ISNULL(",
        x,
        "), 0, 1)) AS DOUBLE)"
      )
    )
  }

  dbplyr::sql_variant(
    scalar = dbplyr::sql_translator(
      .parent = dbplyr::base_scalar,
      as.numeric = function(x) dbplyr::build_sql("CAST(", x, " AS DOUBLE)"),
      as.double = function(x) dbplyr::build_sql("CAST(", x, " AS DOUBLE)"),
      as.integer = function(x) dbplyr::build_sql("CAST(", x, " AS INT)"),
      as.logical = function(x) dbplyr::build_sql("CAST(", x, " AS BOOLEAN)"),
      as.character = function(x) dbplyr::build_sql("CAST(", x, " AS STRING)"),
      as.date = function(x) dbplyr::build_sql("CAST(", x, " AS DATE)"),
      as.Date = function(x) dbplyr::build_sql("CAST(", x, " AS DATE)"),
      paste = function(..., sep = " ") {
        dbplyr::build_sql("CONCAT_WS", list(sep, ...))
      },
      paste0 = function(...) dbplyr::build_sql("CONCAT", list(...)),
      xor = function(x, y) dbplyr::build_sql(x, " ^ ", y),
      or = function(x, y) dbplyr::build_sql(x, " OR ", y),
      and = function(x, y) dbplyr::build_sql(x, " AND ", y),
      `%like%` = function(x, y) dbplyr::build_sql(x, " LIKE ", y),
      `%rlike%` = function(x, y) dbplyr::build_sql(x, " RLIKE ", y),
      `%regexp%` = function(x, y) dbplyr::build_sql(x, " REGEXP ", y),
      ifelse = sql_if_else,
      if_else = sql_if_else,
      grepl = function(x, y) dbplyr::build_sql(y, " RLIKE ", x),
      rowSums = function(x, na.rm = FALSE) {
        x <- rlang::enexpr(x)
        x <- rlang::eval_tidy(x)
        col_names <- x |> colnames()

        if (length(col_names) == 0) {
          dbplyr::sql("0")
        } else {
          as_summand <- function(column) {
            if (!na.rm) {
              list(dbplyr::ident(column))
            } else {
              list(
                dbplyr::sql("IF(ISNULL("),
                dbplyr::ident(column),
                dbplyr::sql("), 0, "),
                dbplyr::ident(column),
                dbplyr::sql(")")
              )
            }
          }
          sum_expr <- list(dbplyr::sql("(")) |>
            append(
              purrr::map(
                col_names[-length(col_names)],
                function(x) {
                  append(as_summand(x), list(dbplyr::sql(" + ")))
                }
              ) |>
                unlist(recursive = FALSE)
            ) |>
            append(
              as_summand(col_names[[length(col_names)]])
            ) |>
            append(list(dbplyr::sql(")"))) |>
            purrr::map(function(x) dbplyr::escape(x, con = con))
          args <- append(sum_expr, list(con = con))

          do.call(dbplyr::build_sql, args)
        }
      },

      # Lubridate date/time functions
      year = function(x) dbplyr::build_sql("YEAR(", x, ")"),
      month = function(x) dbplyr::build_sql("MONTH(", x, ")"),
      day = function(x) dbplyr::build_sql("DAY(", x, ")"),
      mday = function(x) dbplyr::build_sql("DAY(", x, ")"),
      yday = function(x) dbplyr::build_sql("DAYOFYEAR(", x, ")"),
      wday = function(x, label = FALSE, abbr = TRUE, week_start = 1) {
        if (label) {
          if (abbr) {
            dbplyr::build_sql("DATE_FORMAT(", x, ", 'E')")
          } else {
            dbplyr::build_sql("DATE_FORMAT(", x, ", 'EEEE')")
          }
        } else {
          # Databricks WEEKDAY: 0=Monday, 1=Tuesday, ..., 6=Sunday
          # Databricks DAYOFWEEK: 1=Sunday, 2=Monday, ..., 7=Saturday
          # lubridate wday: 1=Sunday, 2=Monday, ..., 7=Saturday (default)
          # Use DAYOFWEEK which matches lubridate's default behavior
          dbplyr::build_sql("DAYOFWEEK(", x, ")")
        }
      },
      week = function(x) dbplyr::build_sql("WEEKOFYEAR(", x, ")"),
      weekday = function(x) dbplyr::build_sql("WEEKDAY(", x, ")"),
      quarter = function(x) dbplyr::build_sql("QUARTER(", x, ")"),
      hour = function(x) dbplyr::build_sql("HOUR(", x, ")"),
      minute = function(x) dbplyr::build_sql("MINUTE(", x, ")"),
      second = function(x) dbplyr::build_sql("SECOND(", x, ")"),

      # Date arithmetic
      today = function() dbplyr::sql("CURRENT_DATE()"),
      now = function() dbplyr::sql("CURRENT_TIMESTAMP()"),

      # Date parsing and formatting
      ymd = function(x) dbplyr::build_sql("DATE(", x, ")"),
      ymd_hms = function(x) dbplyr::build_sql("TIMESTAMP(", x, ")"),
      dmy = function(x) dbplyr::build_sql("TO_DATE(", x, ", 'dd/MM/yyyy')"),
      mdy = function(x) dbplyr::build_sql("TO_DATE(", x, ", 'MM/dd/yyyy')"),

      # Date/time manipulation
      floor_date = function(x, unit = "day") {
        switch(
          unit,
          "second" = dbplyr::build_sql("DATE_TRUNC('second', ", x, ")"),
          "minute" = dbplyr::build_sql("DATE_TRUNC('minute', ", x, ")"),
          "hour" = dbplyr::build_sql("DATE_TRUNC('hour', ", x, ")"),
          "day" = dbplyr::build_sql("DATE_TRUNC('day', ", x, ")"),
          "week" = dbplyr::build_sql("DATE_TRUNC('week', ", x, ")"),
          "month" = dbplyr::build_sql("DATE_TRUNC('month', ", x, ")"),
          "quarter" = dbplyr::build_sql("DATE_TRUNC('quarter', ", x, ")"),
          "year" = dbplyr::build_sql("DATE_TRUNC('year', ", x, ")"),
          dbplyr::build_sql("DATE_TRUNC('day', ", x, ")")
        )
      }
    ),

    aggregate = dbplyr::sql_translator(
      .parent = dbplyr::base_agg,
      n = function() dbplyr::sql("COUNT(*)"),
      count = function() dbplyr::sql("COUNT(*)"),
      n_distinct = function(..., na.rm = NULL) {
        na.rm <- na.rm %||% FALSE
        if (na.rm) {
          dbplyr::build_sql(
            "COUNT(DISTINCT",
            list(...) |>
              purrr::map(
                function(x) {
                  # consider NaN values as NA to match the `na.rm = TRUE`
                  # behavior of `dplyr::n_distinct()`
                  dbplyr::build_sql("NANVL(", x, ", NULL)")
                }
              ),
            ")"
          )
        } else {
          dbplyr::build_sql(
            "COUNT(DISTINCT",
            list(...) |>
              purrr::map(
                function(x) {
                  # wrap each expression in a Spark array to ensure `NULL`
                  # values are counted
                  dbplyr::build_sql("ARRAY(", x, ")")
                }
              ),
            ")"
          )
        }
      },
      cor = dbplyr::sql_aggregate_2("CORR"),
      cov = dbplyr::sql_aggregate_2("COVAR_SAMP"),
      sd = dbplyr::sql_aggregate("STDDEV_SAMP", "sd"),
      var = dbplyr::sql_aggregate("VAR_SAMP", "var"),
      weighted.mean = function(x, w) {
        weighted_mean_sql(x, w)
      }
    ),

    window = dbplyr::sql_translator(
      .parent = dbplyr::base_win,
      lag = function(x, n = 1L, default = NA, order_by = NULL) {
        dbplyr::base_win$lag(
          x = x,
          n = as.integer(n),
          default = default,
          order = order_by
        )
      },
      lead = function(x, n = 1L, default = NA, order_by = NULL) {
        dbplyr::base_win$lead(
          x = x,
          n = as.integer(n),
          default = default,
          order = order_by
        )
      },
      count = function() {
        dbplyr::win_over(
          dbplyr::sql("COUNT(*)"),
          partition = dbplyr::win_current_group()
        )
      },
      n_distinct = dbplyr::win_absent("DISTINCT"),
      cor = win_recycled_params("CORR"),
      cov = win_recycled_params("COVAR_SAMP"),
      sd = dbplyr::win_recycled("STDDEV_SAMP"),
      var = dbplyr::win_recycled("VAR_SAMP"),
      cumprod = function(x) {
        count <- dbplyr::win_cumulative("COUNT")
        values <- dbplyr::win_cumulative("COLLECT_LIST")(
          dbplyr::build_sql("CAST(", x, " AS DOUBLE)")
        )

        # COLLECT_LIST skips NULLs; compare counts to preserve cumprod semantics.
        dbplyr::build_sql(
          "CASE WHEN ", count(dbplyr::sql("*")), " = ", count(x),
          " THEN AGGREGATE(", values,
          ", CAST(1 AS DOUBLE), (acc, v) -> acc * v) END"
        )
      },
      weighted.mean = function(x, w) {
        dbplyr::win_over(
          weighted_mean_sql(x, w),
          partition = dbplyr::win_current_group()
        )
      }
    )
  )
}

# Override dbplyr collect method for proper progress timing
#' Collect query results with proper progress timing for Databricks
#' @inheritParams dbplyr_edition.DatabricksConnection
#' @param sql SQL query to execute
#' @param n Maximum number of rows to collect (-1 for all)
#' @param warn_incomplete Whether to warn if results were truncated
#' @param show_progress If `TRUE`, show progress updates during collection.
#'   Defaults to the connection's `show_progress` setting.
#' @param ... Additional arguments
#' @returns A data frame with query results
#' @family dbplyr methods
#' @export
#' @method db_collect DatabricksConnection
db_collect.DatabricksConnection <- function(
  con,
  sql,
  n = -1,
  warn_incomplete = TRUE,
  show_progress = con@show_progress,
  ...
) {
  db_assert_show_progress(show_progress)

  n <- db_validate_fetch_size(n)
  # Request one extra row only when needed to detect truncation.
  limit <- if (n > 0 && warn_incomplete) n + 1 else n
  out <- dbGetQuery(con, sql, n = limit, show_progress = show_progress, ...)
  if (n >= 0 && nrow(out) > n) {
    out <- out[seq_len(n), , drop = FALSE]
    if (warn_incomplete) {
      cli::cli_warn("Only first {n} results retrieved. Use {.code n = -1} to retrieve all.")
    }
  }
  out
}

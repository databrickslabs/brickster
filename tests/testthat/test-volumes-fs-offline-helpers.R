test_that("volume existence checks return logical results for present and missing paths", {
  state <- new.env(parent = emptyenv())
  perform <- httr2::req_perform
  local_mocked_bindings(
    req_perform = function(req, ...) {
      perform(req, ..., mock = function(req) httr2::response(
        status_code = state$status,
        headers = list("content-type" = "application/json")
      ))
    },
    .package = "httr2"
  )

  purrr::walk(list(db_volume_file_exists, db_volume_dir_exists), function(exists) {
    state$status <- 200L
    expect_true(exists("/Volumes/c/s/v/path", host = "mock_host", token = "mock_token"))
    state$status <- 404L
    expect_false(exists("/Volumes/c/s/v/path", host = "mock_host", token = "mock_token"))
  })
})

test_that("volume existence checks preserve other HTTP errors", {
  state <- new.env(parent = emptyenv())
  perform <- httr2::req_perform
  local_mocked_bindings(
    req_perform = function(req, ...) {
      perform(req, ..., mock = function(req) httr2::response(status_code = state$status))
    },
    .package = "httr2"
  )

  purrr::walk(list(db_volume_file_exists, db_volume_dir_exists), function(exists) {
    purrr::walk(c(400L, 401L, 403L, 429L, 500L, 503L), function(status) {
      state$status <- status
      expect_error(
        exists("/Volumes/c/s/v/path", host = "mock_host", token = "mock_token"),
        class = paste0("httr2_http_", status)
      )
    })
  })
})

test_that("other volume operations still raise HTTP 404 errors", {
  perform <- httr2::req_perform
  local_mocked_bindings(
    req_perform = function(req, ...) {
      perform(req, ..., mock = function(req) httr2::response(status_code = 404))
    },
    .package = "httr2"
  )

  expect_error(
    db_volume_read(
      "/Volumes/c/s/v/path", destination = withr::local_tempfile(),
      host = "mock_host", token = "mock_token", progress = FALSE
    ),
    class = "httr2_http_404"
  )
  purrr::walk(list(db_volume_dir_create, db_volume_delete), function(action) {
    expect_error(
      action("/Volumes/c/s/v/path", host = "mock_host", token = "mock_token"),
      class = "httr2_http_404"
    )
  })
})

test_that("db_volume_dir_delete inspection neither traverses nor performs requests", {
  state <- new.env(parent = emptyenv())
  state$traversals <- 0L
  state$requests <- 0L

  local_mocked_bindings(
    db_volume_recursive_delete_contents = function(...) {
      state$traversals <- state$traversals + 1L
      invisible(NULL)
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform = function(...) {
      state$requests <- state$requests + 1L
      httr2::response(status_code = 204)
    },
    .package = "httr2"
  )

  expect_no_condition(
    req <- db_volume_dir_delete(
      path = "/Volumes/c/s/v/path",
      recursive = TRUE,
      verbose = TRUE,
      perform_request = FALSE,
      host = "mock_host",
      token = "mock_token"
    )
  )

  expect_identical(state$traversals, 0L)
  expect_identical(state$requests, 0L)
  expect_s3_class(req, "httr2_request")
})

test_that("db_volume_dir_delete executes nested deletions before the parent", {
  state <- new.env(parent = emptyenv())
  state$requests <- character()
  root_url <- "https://mock_host/api/2.0/fs/directories/Volumes/c/s/v/path"

  local_mocked_bindings(
    req_perform = function(req, ...) {
      state$requests <- c(state$requests, paste(req$method, req$url))
      if (req$method == "GET") {
        contents <- if (req$url == root_url) {
          list(
            list(name = "root.txt", is_directory = FALSE),
            list(name = "nested", is_directory = TRUE)
          )
        } else {
          list(list(name = "child.txt", is_directory = FALSE))
        }
        return(httr2::response(
          status_code = 200,
          headers = list("content-type" = "application/json"),
          body = charToRaw(jsonlite::toJSON(list(contents = contents), auto_unbox = TRUE))
        ))
      }
      httr2::response(status_code = 204)
    },
    .package = "httr2"
  )

  expect_true(db_volume_dir_delete(
    path = "/Volumes/c/s/v/path",
    recursive = TRUE,
    host = "mock_host",
    token = "mock_token"
  ))
  expect_identical(state$requests, c(
    paste("GET", root_url),
    "DELETE https://mock_host/api/2.0/fs/files/Volumes/c/s/v/path/root.txt",
    paste0("GET ", root_url, "/nested"),
    "DELETE https://mock_host/api/2.0/fs/files/Volumes/c/s/v/path/nested/child.txt",
    paste0("DELETE ", root_url, "/nested"),
    paste("DELETE", root_url)
  ))
})

test_that("db_volume_dir_delete nonrecursive execution only deletes the directory", {
  state <- new.env(parent = emptyenv())
  state$requests <- character()

  local_mocked_bindings(
    req_perform = function(req, ...) {
      state$requests <- c(state$requests, paste(req$method, req$url))
      httr2::response(status_code = 204)
    },
    .package = "httr2"
  )

  expect_true(db_volume_dir_delete(
    path = "/Volumes/c/s/v/path",
    host = "mock_host",
    token = "mock_token"
  ))
  expect_identical(
    state$requests,
    "DELETE https://mock_host/api/2.0/fs/directories/Volumes/c/s/v/path"
  )
})

test_that("db_volume_upload_dir uploads files recursively", {
  local_dir <- withr::local_tempdir()
  subdir <- file.path(local_dir, "nested")
  dir.create(subdir)
  writeLines("a", file.path(local_dir, "f1.txt"))
  writeLines("b", file.path(subdir, "f2.txt"))

  state <- new.env(parent = emptyenv())
  state$created_dirs <- character(0)
  state$upload_paths <- character(0)
  state$performed_n <- NULL

  local_mocked_bindings(
    db_volume_dir_create = function(path, ...) {
      state$created_dirs <- c(state$created_dirs, as.character(path))
      TRUE
    },
    db_volume_action = function(path, perform_request = TRUE, ...) {
      state$upload_paths <- c(state$upload_paths, as.character(path))
      structure(list(path = path), class = "httr2_request")
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(requests, ...) {
      state$performed_n <- length(requests)
      vector("list", length(requests))
    },
    .package = "httr2"
  )

  out <- db_volume_upload_dir(
    local_dir = local_dir,
    volume_dir = "/Volumes/c/s/v/upload",
    overwrite = TRUE,
    recursive = TRUE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_true(out)
  expect_true(any(grepl("/upload$", state$created_dirs)))
  expect_true(any(grepl("/upload/nested$", state$created_dirs)))
  expect_identical(state$performed_n, 2L)
  expect_true(any(grepl("f1.txt$", state$upload_paths)))
  expect_true(any(grepl("nested/f2.txt$", state$upload_paths)))
})

test_that("db_volume_upload_dir creates each shared parent only once", {
  local_dir <- withr::local_tempdir()
  fs::dir_create(fs::path(local_dir, "shared", "deep"))
  files <- fs::path(local_dir, c("root.txt", "shared/a.txt", "shared/b.txt", "shared/deep/c.txt"))
  fs::file_create(files)
  state <- new.env(parent = emptyenv())
  state$created <- character()
  state$uploaded <- character()

  local_mocked_bindings(
    db_volume_dir_create = function(path, ...) {
      state$created <- c(state$created, as.character(path))
      TRUE
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(requests, ...) {
      state$uploaded <- purrr::map_chr(requests, "url")
      list()
    },
    .package = "httr2"
  )

  expect_true(db_volume_upload_dir(
    local_dir,
    "/Volumes/c/s/v",
    host = "mock_host",
    token = "mock_token"
  ))
  expect_identical(state$created, c(
    "/Volumes/c/s/v", "/Volumes/c/s/v/shared", "/Volumes/c/s/v/shared/deep"
  ))
  expect_setequal(state$uploaded, paste0(
    "https://mock_host/api/2.0/fs/files/Volumes/c/s/v/",
    c("root.txt", "shared/a.txt", "shared/b.txt", "shared/deep/c.txt"),
    "?overwrite=true"
  ))
})

test_that("db_volume_upload_dir uploads only top-level files when recursive is FALSE", {
  local_dir <- withr::local_tempdir()
  subdir <- file.path(local_dir, "nested")
  dir.create(subdir)
  writeLines("a", file.path(local_dir, "root.txt"))
  writeLines("b", file.path(subdir, "inner.txt"))

  state <- new.env(parent = emptyenv())
  state$upload_paths <- character(0)

  local_mocked_bindings(
    db_volume_dir_create = function(...) TRUE,
    db_volume_action = function(path, perform_request = TRUE, ...) {
      state$upload_paths <- c(state$upload_paths, as.character(path))
      structure(list(path = path), class = "httr2_request")
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(requests, ...) vector("list", length(requests)),
    .package = "httr2"
  )

  out <- db_volume_upload_dir(
    local_dir = local_dir,
    volume_dir = "/Volumes/c/s/v/upload_flat",
    overwrite = TRUE,
    recursive = FALSE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_true(out)
  expect_true(any(grepl("upload_flat/root.txt$", state$upload_paths)))
  expect_false(any(grepl("upload_flat/inner.txt$", state$upload_paths)))
  expect_false(any(grepl("upload_flat/nested/inner.txt$", state$upload_paths)))
})

test_that("db_volume_dir_delete recursive mode surfaces initial listing errors", {
  state <- new.env(parent = emptyenv())
  state$action_perform <- NULL

  local_mocked_bindings(
    db_volume_list = function(...) {
      stop("list failed")
    },
    db_volume_action = function(perform_request = TRUE, ...) {
      state$action_perform <- perform_request
      TRUE
    },
    .package = "brickster"
  )

  expect_error(
    db_volume_dir_delete(
      path = "/Volumes/c/s/v/path",
      recursive = TRUE,
      perform_request = TRUE,
      host = "mock_host",
      token = "mock_token"
    ),
    "list failed"
  )

  expect_null(state$action_perform)
})

test_that("db_volume_upload_dir warns and short-circuits for empty directories", {
  local_dir <- withr::local_tempdir()
  state <- new.env(parent = emptyenv())
  state$parallel_called <- FALSE

  local_mocked_bindings(
    db_volume_dir_create = function(...) TRUE,
    db_volume_action = function(path, ...) {
      structure(list(path = path), class = "httr2_request")
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(...) {
      state$parallel_called <- TRUE
      list()
    },
    .package = "httr2"
  )

  expect_warning(
    out <- db_volume_upload_dir(
      local_dir = local_dir,
      volume_dir = "/Volumes/c/s/v/empty",
      host = "mock_host",
      token = "mock_token"
    ),
    "No files found in directory"
  )

  expect_true(out)
  expect_false(state$parallel_called)
})

test_that("db_volume_download_dir downloads files recursively", {
  local_dir <- withr::local_tempdir()

  state <- new.env(parent = emptyenv())
  state$download_paths <- character(0)
  state$performed_n <- NULL
  state$parallel_paths <- character(0)

  local_mocked_bindings(
    db_volume_list = function(path, ...) {
      if (identical(as.character(path), "/Volumes/c/s/v/download")) {
        return(list(
          contents = list(
            list(name = "root.txt", is_directory = FALSE),
            list(name = "nested", is_directory = TRUE)
          )
        ))
      }

      if (identical(as.character(path), "/Volumes/c/s/v/download/nested")) {
        return(list(
          contents = list(
            list(name = "inner.txt", is_directory = FALSE)
          )
        ))
      }

      list(contents = list())
    },
    db_volume_action = function(path, destination = NULL, perform_request = TRUE, ...) {
      state$download_paths <- c(state$download_paths, as.character(path))
      structure(list(path = path, destination = destination), class = "httr2_request")
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(requests, paths = NULL, ...) {
      state$performed_n <- length(requests)
      state$parallel_paths <- as.character(paths)
      vector("list", length(requests))
    },
    .package = "httr2"
  )

  out <- db_volume_download_dir(
    volume_dir = "/Volumes/c/s/v/download",
    local_dir = local_dir,
    overwrite = TRUE,
    recursive = TRUE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_true(out)
  expect_identical(state$performed_n, 2L)
  expect_true(any(grepl("/download/root.txt$", state$download_paths)))
  expect_true(any(grepl("/download/nested/inner.txt$", state$download_paths)))
  expect_true(any(grepl("root.txt$", state$parallel_paths)))
  expect_true(any(grepl("nested/inner.txt$", state$parallel_paths)))
})

test_that("db_volume_download_dir encodes volume file paths with spaces", {
  local_dir <- withr::local_tempdir()

  state <- new.env(parent = emptyenv())
  state$request_urls <- character(0)
  state$parallel_paths <- character(0)

  local_mocked_bindings(
    db_volume_list = function(path, ...) {
      if (identical(as.character(path), "/Volumes/c/s/v/download space")) {
        return(list(
          contents = list(
            list(name = "my custom report.txt", is_directory = FALSE)
          )
        ))
      }

      list(contents = list())
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(requests, paths = NULL, ...) {
      state$request_urls <- purrr::map_chr(requests, \(req) req$url)
      state$parallel_paths <- as.character(paths)
      vector("list", length(requests))
    },
    .package = "httr2"
  )

  out <- db_volume_download_dir(
    volume_dir = "/Volumes/c/s/v/download space",
    local_dir = local_dir,
    overwrite = TRUE,
    recursive = TRUE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_true(out)
  expect_identical(length(state$request_urls), 1L)
  expect_match(state$request_urls[[1]], "download%20space/my%20custom%20report[.]txt")
  expect_false(grepl("my custom report.txt", state$request_urls[[1]], fixed = TRUE))
  expect_true(any(grepl("my custom report.txt$", state$parallel_paths)))
})

test_that("db_volume_download_dir downloads only top-level files when recursive is FALSE", {
  local_dir <- withr::local_tempdir()

  state <- new.env(parent = emptyenv())
  state$list_paths <- character(0)
  state$download_paths <- character(0)
  state$parallel_paths <- character(0)

  local_mocked_bindings(
    db_volume_list = function(path, ...) {
      state$list_paths <- c(state$list_paths, as.character(path))

      if (identical(as.character(path), "/Volumes/c/s/v/download_flat")) {
        return(list(
          contents = list(
            list(name = "root.txt", is_directory = FALSE),
            list(name = "nested", is_directory = TRUE)
          )
        ))
      }

      if (identical(as.character(path), "/Volumes/c/s/v/download_flat/nested")) {
        return(list(
          contents = list(
            list(name = "inner.txt", is_directory = FALSE)
          )
        ))
      }

      list(contents = list())
    },
    db_volume_action = function(path, destination = NULL, perform_request = TRUE, ...) {
      state$download_paths <- c(state$download_paths, as.character(path))
      structure(list(path = path, destination = destination), class = "httr2_request")
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(requests, paths = NULL, ...) {
      state$parallel_paths <- as.character(paths)
      vector("list", length(requests))
    },
    .package = "httr2"
  )

  out <- db_volume_download_dir(
    volume_dir = "/Volumes/c/s/v/download_flat",
    local_dir = local_dir,
    overwrite = TRUE,
    recursive = FALSE,
    host = "mock_host",
    token = "mock_token"
  )

  expect_true(out)
  expect_identical(state$list_paths, "/Volumes/c/s/v/download_flat")
  expect_true(any(grepl("root.txt$", state$download_paths)))
  expect_false(any(grepl("inner.txt$", state$download_paths)))
  expect_true(any(grepl("root.txt$", state$parallel_paths)))
  expect_false(any(grepl("inner.txt$", state$parallel_paths)))
})

test_that("db_volume_download_dir errors when local files exist and overwrite is FALSE", {
  local_dir <- withr::local_tempdir()
  file.create(file.path(local_dir, "root.txt"))

  state <- new.env(parent = emptyenv())
  state$action_called <- FALSE
  state$parallel_called <- FALSE

  local_mocked_bindings(
    db_volume_list = function(path, ...) {
      if (identical(as.character(path), "/Volumes/c/s/v/download_existing")) {
        return(list(
          contents = list(
            list(name = "root.txt", is_directory = FALSE)
          )
        ))
      }
      list(contents = list())
    },
    db_volume_action = function(...) {
      state$action_called <- TRUE
      structure(list(), class = "httr2_request")
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(...) {
      state$parallel_called <- TRUE
      list()
    },
    .package = "httr2"
  )

  expect_error(
    db_volume_download_dir(
      volume_dir = "/Volumes/c/s/v/download_existing",
      local_dir = local_dir,
      overwrite = FALSE,
      recursive = TRUE,
      host = "mock_host",
      token = "mock_token"
    ),
    "already exist"
  )

  expect_false(state$action_called)
  expect_false(state$parallel_called)
})

test_that("db_volume_download_dir warns and short-circuits for empty directories", {
  local_dir <- withr::local_tempdir()
  state <- new.env(parent = emptyenv())
  state$parallel_called <- FALSE

  local_mocked_bindings(
    db_volume_list = function(...) list(contents = list()),
    db_volume_action = function(path, destination = NULL, ...) {
      structure(list(path = path, destination = destination), class = "httr2_request")
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(...) {
      state$parallel_called <- TRUE
      list()
    },
    .package = "httr2"
  )

  expect_warning(
    out <- db_volume_download_dir(
      volume_dir = "/Volumes/c/s/v/empty",
      local_dir = local_dir,
      host = "mock_host",
      token = "mock_token"
    ),
    "No files found in volume directory"
  )

  expect_true(out)
  expect_false(state$parallel_called)
})

test_that("volume directory downloads follow empty and nested listing pages", {
  state <- new.env(parent = emptyenv())
  state$pages <- character()
  state$downloads <- character()
  local_mocked_bindings(
    db_volume_list = function(path, page_token = NULL, ...) {
      state$pages <- c(state$pages, paste(path, page_token %||% "first"))
      if (path == "/Volumes/c/s/v") {
        if (is.null(page_token)) {
          return(list(contents = list(list(name = "a.txt", is_directory = FALSE)), next_page_token = "empty"))
        }
        if (page_token == "empty") return(list(contents = list(), next_page_token = "last"))
        return(list(contents = list(list(name = "nested", is_directory = TRUE), list(name = "b.txt", is_directory = FALSE))))
      }
      if (is.null(page_token)) {
        return(list(contents = list(list(name = "c.txt", is_directory = FALSE)), next_page_token = "nested-last"))
      }
      list(contents = list(list(name = "d.txt", is_directory = FALSE)))
    },
    .package = "brickster"
  )
  local_mocked_bindings(
    req_perform_parallel = function(requests, ...) {
      state$downloads <- purrr::map_chr(requests, "url")
      list()
    },
    .package = "httr2"
  )

  expect_true(db_volume_download_dir(
    "/Volumes/c/s/v", withr::local_tempdir(), host = "mock_host", token = "mock_token"
  ))
  expect_identical(state$pages, c(
    "/Volumes/c/s/v first", "/Volumes/c/s/v empty", "/Volumes/c/s/v last",
    "/Volumes/c/s/v/nested first", "/Volumes/c/s/v/nested nested-last"
  ))
  expect_setequal(state$downloads, paste0(
    "https://mock_host/api/2.0/fs/files/Volumes/c/s/v/",
    c("a.txt", "b.txt", "nested/c.txt", "nested/d.txt")
  ))
})

test_that("recursive volume deletion lists all pages before deleting contents", {
  state <- new.env(parent = emptyenv())
  state$actions <- character()
  local_mocked_bindings(
    db_volume_list = function(path, page_token = NULL, ...) {
      state$actions <- c(state$actions, paste("list", page_token %||% "first"))
      list(
        contents = list(list(name = if (is.null(page_token)) "a.txt" else "b.txt", is_directory = FALSE)),
        next_page_token = if (is.null(page_token)) "second" else NULL
      )
    },
    db_volume_delete = function(path, ...) {
      state$actions <- c(state$actions, paste("delete", as.character(path)))
      TRUE
    },
    db_volume_action = function(path, ...) {
      state$actions <- c(state$actions, paste("delete", as.character(path)))
      TRUE
    },
    .package = "brickster"
  )

  expect_true(db_volume_dir_delete("/Volumes/c/s/v/path", recursive = TRUE, host = "mock_host", token = "mock_token"))
  expect_identical(state$actions, c(
    "list first", "list second", "delete /Volumes/c/s/v/path/a.txt",
    "delete /Volumes/c/s/v/path/b.txt", "delete /Volumes/c/s/v/path"
  ))
})

test_that("recursive deletion stops on a child deletion error and ignores unrelated metadata", {
  state <- new.env(parent = emptyenv())
  state$deletes <- character()
  local_mocked_bindings(
    db_volume_list = function(...) list(
      metadata = list(list(name = "ignore.txt")),
      contents = list(list(name = "locked.txt"), list(name = "next.txt"))
    ),
    db_volume_action = function(path, ...) {
      state$deletes <- c(state$deletes, as.character(path))
      if (endsWith(path, "/locked.txt")) stop("Permission denied for locked.txt")
      TRUE
    },
    .package = "brickster"
  )

  expect_error(
    db_volume_dir_delete("/Volumes/c/s/v", recursive = TRUE, host = "mock_host", token = "mock_token"),
    "Permission denied for locked.txt"
  )
  expect_identical(state$deletes, "/Volumes/c/s/v/locked.txt")
})

test_that("a negative deletion result stops recursive deletion before the parent", {
  local_mocked_bindings(
    db_volume_list = function(...) list(contents = list(list(name = "child.txt"))),
    db_volume_action = function(path, ...) {
      expect_identical(as.character(path), "/Volumes/c/s/v/child.txt")
      FALSE
    },
    .package = "brickster"
  )
  expect_error(
    db_volume_dir_delete("/Volumes/c/s/v", recursive = TRUE, host = "mock_host", token = "mock_token"),
    "Could not delete.*child.txt"
  )
})

test_that("volume directory traversal rejects repeated page tokens", {
  local_mocked_bindings(
    db_volume_list = function(...) list(contents = list(), next_page_token = "again"),
    .package = "brickster"
  )
  expect_error(
    db_volume_list_files_recursive("/Volumes/c/s/v", host = "mock_host", token = "mock_token"),
    "repeated.*page token"
  )
})

test_that("recursive deletion stops before mutations on a repeated listing token", {
  state <- new.env(parent = emptyenv())
  state$deletes <- 0L
  local_mocked_bindings(
    db_volume_list = function(...) list(
      contents = list(list(name = "keep.txt", is_directory = FALSE)),
      next_page_token = "again"
    ),
    db_volume_action = function(...) {
      state$deletes <- state$deletes + 1L
      TRUE
    },
    .package = "brickster"
  )
  expect_error(
    db_volume_dir_delete("/Volumes/c/s/v", recursive = TRUE, host = "mock_host", token = "mock_token"),
    "repeated.*page token"
  )
  expect_identical(state$deletes, 0L)
})

test_that("recursive deletion stops before mutations when a later listing page fails", {
  state <- new.env(parent = emptyenv())
  state$deletes <- 0L
  local_mocked_bindings(
    db_volume_list = function(page_token = NULL, ...) {
      if (!is.null(page_token)) stop("Listing page failed: permission denied")
      list(contents = list(list(name = "keep.txt", is_directory = FALSE)), next_page_token = "second")
    },
    db_volume_action = function(...) {
      state$deletes <- state$deletes + 1L
      TRUE
    },
    .package = "brickster"
  )
  expect_error(
    db_volume_dir_delete("/Volumes/c/s/v", recursive = TRUE, host = "mock_host", token = "mock_token"),
    "permission denied"
  )
  expect_identical(state$deletes, 0L)
})

test_that("nested listing failures propagate through recursive deletion", {
  state <- new.env(parent = emptyenv())
  state$deletes <- 0L
  local_mocked_bindings(
    db_volume_list = function(path, ...) {
      if (endsWith(path, "/nested")) stop("Nested listing failed")
      list(contents = list(list(name = "nested", is_directory = TRUE)))
    },
    db_volume_action = function(...) {
      state$deletes <- state$deletes + 1L
      TRUE
    },
    .package = "brickster"
  )
  expect_error(
    db_volume_dir_delete("/Volumes/c/s/v", recursive = TRUE, host = "mock_host", token = "mock_token"),
    "Nested listing failed"
  )
  expect_identical(state$deletes, 0L)
})

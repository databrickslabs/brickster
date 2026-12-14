make_inline_test_result <- function() {
  rows <- list(
    list("0", NULL), list("1", NULL),
    list("2", "two"), list("3", "three"),
    list("4", NULL), list("5", "five")
  )
  chunks <- purrr::map(0:2, function(index) {
    chunk <- list(
      chunk_index = index,
      row_offset = index * 2L,
      row_count = 2L,
      data_array = rows[index * 2L + seq_len(2L)]
    )
    if (index < 2L) {
      chunk$next_chunk_index <- index + 1L
    }
    chunk
  })

  list(
    chunks = chunks,
    response = list(
      statement_id = "stmt-inline",
      status = list(state = "SUCCEEDED"),
      manifest = list(
        format = "JSON_ARRAY",
        total_chunk_count = 3L,
        total_row_count = 6L,
        schema = list(columns = list(
          list(name = "id", type_name = "LONG"),
          list(name = "label", type_name = "STRING")
        )),
        chunks = purrr::map(chunks, function(chunk) {
          chunk[c("chunk_index", "row_offset", "row_count")]
        })
      ),
      result = chunks[[1]]
    )
  )
}

make_external_test_result <- function() {
  response <- make_inline_test_result()$response
  response$manifest$format <- "ARROW_STREAM"
  response$manifest$schema$columns <- list(list(name = "id", type_name = "INT"))
  response$result <- list(external_links = list(list(external_link = "https://files.test/0")))
  response
}

ipc_response <- function(index) {
  stream <- rawConnection(raw(), "wb")
  on.exit(close(stream))
  nanoarrow::write_nanoarrow(data.frame(id = 2L * index + 0:1), stream)
  httr2::response(body = rawConnectionValue(stream))
}

external_chunk_response <- function(req) {
  index <- as.integer(sub(".*/", "", req$url))
  if (startsWith(req$url, "https://files.test/")) {
    expect_null(req$headers$Authorization)
    return(ipc_response(index))
  }
  expect_match(req$url, "/result/chunks/[0-9]+$")
  content <- list(external_links = list(list(external_link = paste0("https://files.test/", index))))
  httr2::response(
    headers = list("content-type" = "application/json"),
    body = charToRaw(jsonlite::toJSON(content, auto_unbox = TRUE))
  )
}

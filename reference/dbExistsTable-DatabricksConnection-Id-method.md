# Check if table exists (Id method)

Check if table exists (Id method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,Id'
dbExistsTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  Table name as Id object

- ...:

  Additional arguments (ignored)

## Value

`TRUE` if the table exists or `FALSE` if the warehouse reports a missing
table or view. Other errors, including permission failures, propagate.

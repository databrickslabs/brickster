# Check if table exists (AsIs method)

Check if table exists (AsIs method)

## Usage

``` r
# S4 method for class 'DatabricksConnection,AsIs'
dbExistsTable(conn, name, ...)
```

## Arguments

- conn:

  A DatabricksConnection object

- name:

  Table name as AsIs object (from I())

- ...:

  Additional arguments (ignored)

## Value

`TRUE` if the table exists or `FALSE` if the warehouse reports a missing
table or view. Other errors, including permission failures, propagate.

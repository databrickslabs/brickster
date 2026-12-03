# read_databrickscfg errors name the missing profile

    Code
      read_databrickscfg("host", profile = "missing-profile")
    Condition
      Error in `read_databrickscfg()`:
      ! Profile "missing-profile" not found in 'databricks.cfg':
      x Need to specify "missing-profile" profile within 'databricks.cfg' file.

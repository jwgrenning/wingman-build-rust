
lambda { |stdout,stderr,status|
  output = stdout + stderr
  return :red   if /test result: FAILED/.match(output)
  # cargo prints a summary for the lib, the integration tests, and the
  # doc-tests. A target with no tests still says ok. Green needs a summary
  # that actually passed something.
  return :green if /test result: ok\. [1-9]\d* passed/.match(output)
  return :amber
}

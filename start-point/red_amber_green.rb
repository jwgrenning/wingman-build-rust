
lambda { |stdout,stderr,status|
  output = stdout + stderr
  return :red   if /test result: FAILED/.match(output)
  return :green if /test result: ok\. [1-9]\d* passed/.match(output)
  return :amber
}

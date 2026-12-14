# The benchmark generates its input

A large real page cannot be committed (fixtures are small) and fetching one makes the numbers depend on the network and on the page changing.
The generated page has the shape of real markup, and a file path can be given to measure a real page.
Rejected: a test with a time limit, which is flaky in CI.

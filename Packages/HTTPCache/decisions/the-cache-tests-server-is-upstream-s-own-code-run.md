# The cache tests' server is upstream's own code, run in JavaScriptCore

The owner chose this over keeping a Swift port (#2663), so that what the tests measure against is upstream's server and not our reading of it.
JavaScriptCore's framework cannot load modules, so `script/export-cache-tests` turns `handle-test.mjs` and its imports into one plain script, each module a function that returns its exports.
Rejected: loading the modules in the `jsc` shell, which the repo allows only in offline scripts; and running the server with Node, which the repo does not run.
The server's own HTTP front (`server.mjs`) is not run: the tests call `handleTest` with the request and response objects Node would make, so nothing Node adds to a response by itself, such as `Date`, is there.

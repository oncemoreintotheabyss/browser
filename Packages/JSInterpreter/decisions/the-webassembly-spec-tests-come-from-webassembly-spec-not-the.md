# The WebAssembly spec tests come from WebAssembly/spec, not the WebAssembly/testsuite mirror

The specification's repository is where the tests are written and reviewed with the text they test, so its `test/core` is the standard as merged; a sparse fetch of that one folder keeps the rest of the repository out.
Rejected: the mirror, which copies the same scripts and adds folders for proposals that are not in the standard, which would count work the standard does not ask for.
A script with no `assert_*` command (seven, which only check that their modules are valid) counts as one test.

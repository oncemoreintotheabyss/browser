// The adapter's testharnessreport.js, served in place of upstream's, as a browser's test
// runner serves its own: no output into the page, and the results written to the console
// on one line the adapter reads back.
setup({ output: false });
add_completion_callback(function (tests, harnessStatus) {
  console.log("\u0001testharness-results " + JSON.stringify({
    status: harnessStatus.status,
    message: harnessStatus.message,
    tests: tests.map(function (test) {
      return { name: test.name, status: test.status, message: test.message };
    })
  }));
});

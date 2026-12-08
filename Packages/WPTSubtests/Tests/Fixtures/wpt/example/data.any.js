// META: script=/common/subset-tests.js

// The pattern of url/url-constructor.any.js: one subtest loads the data, then one subtest per
// case.
promise_test(
  () => fetch("resources/cases.json").then((response) => response.json()).then(runTests),
  "Loading data…"
);

function runTests(cases) {
  for (const testCase of cases) {
    if (typeof testCase === "string") {
      continue;
    }
    subsetTest(test, () => {
      assert_equals(testCase.input.toUpperCase(), testCase.output);
    }, `Upper case: ${testCase.input}`);
  }
}

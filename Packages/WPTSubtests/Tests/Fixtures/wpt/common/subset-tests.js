// A stand-in for web-platform-tests' common/subset-tests.js: with no variant in the URL, every
// subtest runs.
function shouldRunSubTest(index) {
  return location.search === "" || index >= 0;
}

function subsetTest(testFunction, ...args) {
  return testFunction(...args);
}

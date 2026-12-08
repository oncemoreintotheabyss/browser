// A global the stand-in does not define, read at the top level before any subtest.
const supportsFeature = "someMethod" in UndefinedInterface.prototype;

test(() => {
  assert_true(supportsFeature);
}, "the feature exists");

test(() => {}, "a second subtest");

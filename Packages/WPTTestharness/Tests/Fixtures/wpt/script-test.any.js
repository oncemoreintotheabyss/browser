// META: title=A script test
// META: script=support/helper.js
// META: timeout=long

test(() => {
  assert_equals(helperValue, 3);
}, "metadata scripts run first");

test(() => {
  assert_equals(document.title, "A script test");
  assert_true(GLOBAL.isWindow());
  assert_false(GLOBAL.isWorker());
}, "the page is a window with the metadata's title");

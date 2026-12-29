// META: script=/resources/testdriver.js
// META: script=/resources/testdriver-vendor.js

promise_test(async () => {
  const cookie = await test_driver.get_named_cookie("kept");
  assert_equals(cookie.value, "1");
  assert_equals(cookie.path, "/");
  assert_equals(cookie.domain, "web-platform.test");
  assert_true(cookie.secure);
  assert_true(cookie.httpOnly);
  assert_equals(cookie.expiry, 1893456000);
  assert_equals(cookie.sameSite, "Lax");
}, "get_named_cookie answers with the driver's cookie");

promise_test(async (t) => {
  await promise_rejects_js(t, Error, test_driver.get_named_cookie("missing"));
}, "get_named_cookie rejects for a cookie the driver does not have");

promise_test(async () => {
  await test_driver.delete_all_cookies();
  const cookies = await test_driver.get_all_cookies();
  assert_equals(cookies.length, 0);
}, "delete_all_cookies deletes the driver's cookies");

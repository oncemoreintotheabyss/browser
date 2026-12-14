promise_test(async () => {
  const response = await fetch("support/data.txt");
  assert_equals(await response.text(), "/support/data.txt");
}, "fetch() is answered by the page's fetcher");

promise_test(async (t) => {
  await new Promise((resolve) => t.step_timeout(resolve, 10));
  const [first, second] = await Promise.all([fetch("one"), fetch("two")]);
  assert_equals(await first.text(), "/one");
  assert_equals(await second.text(), "/two");
}, "fetches started after a timer are answered too");

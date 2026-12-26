promise_test(async () => {
  const response = await fetch("support/host.sub.txt");
  assert_equals(response.status, 200);
  assert_equals(await response.text(), "web-platform.test\n");
}, "a fetched file is the checkout's, with the server's substitutions");

promise_test(async () => {
  const response = await fetch("support/data-file.txt");
  assert_equals(await response.text(), "{{host}}\n");
}, "a file whose name does not ask for substitutions is served as it is");

promise_test(async () => {
  const response = await fetch("support/not-there.txt");
  assert_equals(response.status, 404);
}, "a file the checkout does not have is a 404");

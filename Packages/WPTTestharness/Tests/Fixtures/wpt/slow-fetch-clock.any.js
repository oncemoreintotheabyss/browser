// The page's fetcher holds each answer for 1.5 s of real time.
promise_test(async () => {
  const before = Date.now();
  const response = await fetch("slow");
  assert_equals(await response.text(), "/slow");
  assert_less_than(Date.now() - before, 1500);
}, "Date.now() does not count the time a fetch waits for the network");

promise_test(async () => {
  const before = Date.now();
  await new Promise(resolve => setTimeout(resolve, 1000));
  await fetch("slow");
  const elapsed = Date.now() - before;
  assert_greater_than_equal(elapsed, 1000);
  assert_less_than(elapsed, 2500);
}, "Date.now() still counts a timer's wait around a fetch");

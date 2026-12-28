// The run's wall clock starts at 2026-01-01T00:00:00Z and moves only when the page's fetcher,
// before each answer, moves it on by 1.5 s, as a slow network would.
test(() => {
  assert_equals(Date.now(), 1767225600000);
}, "Date.now() reads the run's wall clock");

promise_test(async () => {
  const before = Date.now();
  const response = await fetch("slow");
  assert_equals(await response.text(), "/slow");
  assert_equals(Date.now() - before, 0);
}, "Date.now() does not count the time a fetch waits for the network");

promise_test(async () => {
  const before = Date.now();
  await new Promise(resolve => setTimeout(resolve, 1000));
  await fetch("slow");
  assert_equals(Date.now() - before, 1000);
}, "Date.now() still counts a timer's wait around a fetch");

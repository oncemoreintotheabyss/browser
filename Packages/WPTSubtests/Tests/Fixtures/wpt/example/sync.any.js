// META: global=window,worker
// META: title=Three synchronous subtests

test(() => {
  assert_equals(1 + 1, 2);
}, "addition");

test(() => {
  assert_true(true);
}, "truth");

async_test((t) => {
  t.step_timeout(t.step_func_done(() => {}), 0);
}, "a timeout");

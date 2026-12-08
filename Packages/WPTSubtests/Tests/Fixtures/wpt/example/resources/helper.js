function helperValue() {
  return 42;
}

test(() => {
  assert_equals(typeof helperValue, "function");
}, "the helper loads");

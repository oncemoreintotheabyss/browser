test(() => {
  const headers = new Headers([["a", "1"]]);
  assert_equals(headers.get("a"), "1");
}, "the page's header rules give it a Headers class");

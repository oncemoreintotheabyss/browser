test(() => {
  const pattern = new URLPattern({ pathname: "/a" });
  assert_equals(pattern.pathname, "/fixed");
}, "the page's pattern compiler gives it a URLPattern class");

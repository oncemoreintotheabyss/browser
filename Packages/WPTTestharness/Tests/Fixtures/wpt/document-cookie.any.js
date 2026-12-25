test(() => {
  document.cookie = "a=1; path=/";
  document.cookie = "b=2";
  assert_equals(document.cookie, "a=1; b=2");
}, "document.cookie is answered by the cookies the page's caller gives");

promise_test(async () => {
  await cookieStore.set("a", "1");
  const cookie = await cookieStore.get("a");
  assert_equals(cookie.value, "1");
}, "cookieStore is answered by the cookies the page's caller gives");

promise_test(async (t) => {
  await new Promise((resolve) => t.step_timeout(resolve, 10));
  await cookieStore.set("b", "2");
  const [response, cookies] = await Promise.all([fetch("one"), cookieStore.getAll()]);
  assert_equals(await response.text(), "/one");
  assert_equals(cookies.map((cookie) => cookie.name).join(), "a,b");
}, "cookie answers and fetch answers both run");

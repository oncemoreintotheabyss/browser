// META: script=support/hosts.sub.js
// META: script=support/piped.js?pipe=sub
// META: script=support/plain.js

test(() => {
  assert_equals(HOSTS, "web-platform.test www1.web-platform.test not-web-platform.test www2.not-web-platform.test 8000 8444");
}, "a .sub. script is substituted");

test(() => {
  assert_equals(PIPED, "9000 {{unknown}}");
}, "a script asked for with pipe=sub is substituted, but not a template it does not know");

test(() => {
  // Split, so that the substitution of this file leaves it alone.
  assert_equals(PLAIN, "{" + "{host}}");
}, "another script is not");

test(() => {
  assert_equals("{{domains[élève]}}", "xn--lve-6lad.web-platform.test");
}, "the test file is substituted");

test(() => {
  const first = "{{uuid()}}";
  const second = "{{uuid()}}";
  assert_regexp_match(first, /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  assert_not_equals(first, second);
}, "each uuid() is a new version 4 UUID");

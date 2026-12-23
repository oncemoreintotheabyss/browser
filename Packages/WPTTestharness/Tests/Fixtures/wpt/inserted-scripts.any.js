function insertScript(attributes, text) {
  const script = document.createElement("script");
  for (const [name, value] of Object.entries(attributes)) script.setAttribute(name, value);
  if (text !== undefined) script.textContent = text;
  return new Promise((resolve) => {
    script.onload = () => resolve("load");
    script.onerror = () => resolve("error");
    document.head.appendChild(script);
  });
}

test(() => {
  window.inlineRan = false;
  const script = document.createElement("script");
  script.textContent = "window.inlineRan = true;";
  document.head.appendChild(script);
  assert_true(window.inlineRan);
}, "an inline script runs as it is inserted");

test(() => {
  window.dataBlockRan = false;
  const script = document.createElement("script");
  script.type = "text/plain";
  script.textContent = "window.dataBlockRan = true;";
  document.head.appendChild(script);
  assert_false(window.dataBlockRan);
}, "a data block does not run");

promise_test(async () => {
  assert_equals(await insertScript({ src: "support/inserted.js" }), "load");
  assert_equals(window.insertedRan, 1);
}, "an external script is fetched, runs, and fires load");

promise_test(async () => {
  assert_equals(await insertScript({ src: "support/missing.js" }), "error");
}, "a script that is not found fires error");

promise_test(async () => {
  assert_equals(await insertScript({ src: "" }), "error");
}, "an empty src fires error");

promise_test(async () => {
  assert_equals(await insertScript({ src: "support/inserted.js", type: "module" }), "error");
}, "an external module script fires error until modules run");

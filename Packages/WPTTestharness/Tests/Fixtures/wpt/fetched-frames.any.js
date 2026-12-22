async_test(t => {
  const frame = document.createElement("iframe");
  frame.src = "support/fetched.html";
  frame.addEventListener("load", t.step_func_done(() => {
    assert_equals(frame.contentDocument.body.textContent, "/support/fetched.html");
  }));
  document.body.appendChild(frame);
}, "an iframe's document is fetched by the page's fetcher");

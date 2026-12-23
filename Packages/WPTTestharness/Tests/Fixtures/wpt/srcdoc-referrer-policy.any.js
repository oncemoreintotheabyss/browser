promise_test(async () => {
  const loaded = new Promise((resolve) => {
    const frame = document.createElement("iframe");
    frame.srcdoc = "<script>fetch('/support/from-page-srcdoc-frame')<\/script>";
    frame.addEventListener("load", resolve);
    document.body.appendChild(frame);
  });
  await loaded;
}, "a srcdoc document under the page fetches with the policy it inherits");

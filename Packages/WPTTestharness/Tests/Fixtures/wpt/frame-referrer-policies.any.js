function loadFrame(src) {
  return new Promise((resolve) => {
    const frame = document.createElement("iframe");
    frame.src = src;
    frame.addEventListener("load", resolve);
    document.body.appendChild(frame);
  });
}

promise_test(async () => {
  const srcdocFetched = new Promise((resolve) => addEventListener("message", resolve));
  await loadFrame("/support/policy-header-frame.html");
  await loadFrame("/support/policy-meta-frame.html");
  await srcdocFetched;
}, "each frame's document has the referrer policy its response and its meta elements give it");

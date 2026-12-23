function loadFrame(src, sandbox) {
  return new Promise((resolve) => {
    const frame = document.createElement("iframe");
    if (sandbox !== undefined) frame.setAttribute("sandbox", sandbox);
    frame.src = src;
    frame.addEventListener("load", resolve);
    document.body.appendChild(frame);
  });
}

promise_test(async () => {
  await fetch("/support/from-page");
  await loadFrame("http://www1.web-platform.test:8000/support/fetching-frame.html");
  await loadFrame(
    "data:text/html,%3Cscript%3Efetch('http://web-platform.test:8000/support/from-data-frame')%3C/script%3E");
  await loadFrame("/support/sandboxed-frame.html", "allow-scripts");
}, "each frame's document fetches from its own origin");

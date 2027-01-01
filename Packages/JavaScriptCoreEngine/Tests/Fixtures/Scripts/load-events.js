// Logs each event of the document's loading: its type, where it is heard, its target, its
// readiness, whether it is trusted and bubbles, and that a microtask runs between listeners.
const log = (place) => (event) => {
  const target = event.target === document ? "document" : "other";
  console.log(`${event.type} at ${place}: ${target} ${document.readyState} ${event.isTrusted} ${event.bubbles}`);
  Promise.resolve().then(() => console.log("microtask"));
};
document.onreadystatechange = log("document");
document.addEventListener("DOMContentLoaded", log("document"));
window.addEventListener("DOMContentLoaded", log("window"));
document.addEventListener("load", log("document"));
window.addEventListener("load", log("window"));
window.onpageshow = (event) => console.log(`pageshow ${event.target === document} ${event.persisted}`);
console.log(document.readyState, document.implementation.createHTMLDocument("").readyState);

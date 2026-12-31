// A window whose error handlers throw: each is reported once, to the console, and the other
// listeners still hear the first error.
window.onerror = () => {
  throw new Error("from onerror");
};
window.addEventListener("error", () => {
  throw new Error("from the listener");
});
window.addEventListener("error", (event) => {
  console.log(`error event: ${event.error.message}`);
});
const target = new EventTarget();
target.addEventListener("ping", () => {
  throw new Error("from the page");
});
target.addEventListener("ping", () => console.log("next listener"));
target.dispatchEvent(new Event("ping"));
target.dispatchEvent(new Event("ping"));

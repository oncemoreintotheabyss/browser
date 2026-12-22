const frame = document.createElement("iframe");
document.body.appendChild(frame);
const inner = frame.contentDocument.createElement("iframe");
frame.contentDocument.body.appendChild(inner);
window.seen = [];
const listen = (window, name) => {
  window.addEventListener("pagehide", (event) => seen.push(`${name} pagehide ${event.persisted}`));
  window.addEventListener("unload", () => seen.push(`${name} unload`));
};
listen(frame.contentWindow, "blank");
listen(inner.contentWindow, "inner");
frame.src = "child.html";
console.log(seen.length);

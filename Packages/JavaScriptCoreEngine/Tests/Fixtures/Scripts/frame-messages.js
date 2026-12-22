const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
const seen = [];
window.addEventListener("message", (event) => {
  seen.push(`parent ${event.data.text} ${event.source === child} ${event.origin}`);
});
child.addEventListener("message", (event) => {
  seen.push(`child ${event.data.text} ${event.source === window} ${event.origin} ${event.isTrusted}`);
  event.source.postMessage({ text: "pong" }, "*");
});
child.postMessage({ text: "ping" }, "/");
child.postMessage({ text: "elsewhere" }, "https://example.com");
let thrown = "";
try {
  child.postMessage("x", "not a url");
} catch (error) {
  thrown = error.name;
}
console.log(seen.length, thrown);
window.report = () => console.log(seen.join(", "));

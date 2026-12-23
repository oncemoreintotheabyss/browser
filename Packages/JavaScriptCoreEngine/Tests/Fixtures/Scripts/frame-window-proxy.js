const frame = document.createElement("iframe");
frame.srcdoc = "<p>child";
document.body.appendChild(frame);
window.blankWindow = frame.contentWindow;
window.seen = [];
window.addEventListener("message", (event) => {
  seen.push(`${event.data} ${event.source === blankWindow}`);
});

const frame = document.createElement("iframe");
frame.src = "child.html";
window.frameLoads = [];
frame.addEventListener("load", () => {
  frameLoads.push(`${frame.contentWindow.marker} ${frame.contentWindow.location.href}`);
});
document.body.appendChild(frame);
window.blankWindow = frame.contentWindow;
console.log(frame.src, frameLoads.length, frame.contentWindow.location.href);

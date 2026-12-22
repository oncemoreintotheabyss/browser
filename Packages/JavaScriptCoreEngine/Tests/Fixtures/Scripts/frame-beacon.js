const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
console.log(child.location.href, child.navigator.sendBeacon("beacon", "data"));
frame.remove();

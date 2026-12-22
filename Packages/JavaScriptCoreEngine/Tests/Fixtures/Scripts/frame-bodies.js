const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
const form = new FormData();
form.append("a", "b");
const sent = [
  child.navigator.sendBeacon("buffer", new Uint8Array([104, 105]).buffer),
  child.navigator.sendBeacon("blob", new Blob(["blob"], { type: "text/plain" })),
  child.navigator.sendBeacon("form", form),
  child.navigator.sendBeacon("params", new URLSearchParams("x=y")),
];
console.log(sent.join(" "), child.Blob.prototype.slice.call(new Blob(["abc"]), 1).size,
  new child.Blob([new Blob(["one"]), new ArrayBuffer(2)]).size);
frame.remove();

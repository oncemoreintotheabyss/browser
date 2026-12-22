const frame = document.createElement("iframe");
const seen = [];
frame.onload = (event) => seen.push(`frame ${event.type}`);
console.log(typeof frame.onload, document.onclick, window.onmessage);
onload = () => seen.push("window load");
document.body.appendChild(frame);
window.dispatchEvent(new Event("load"));
document.onclick = function () { seen.push(`document ${this === document}`); };
document.dispatchEvent(new Event("click"));
frame.onload = null;
console.log(seen.join(", "), frame.onload, "onload" in HTMLElement.prototype,
  Object.getOwnPropertyDescriptor(window, "onmessage") !== undefined);

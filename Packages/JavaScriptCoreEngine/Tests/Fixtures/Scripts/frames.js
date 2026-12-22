const frame = document.createElement("iframe");
const loads = [];
frame.addEventListener("load", (event) => {
  loads.push(`${event.isTrusted} ${frame.contentWindow !== null}`);
});
console.log(frame instanceof HTMLIFrameElement, frame.contentWindow, frame.contentDocument, window.length);
document.body.appendChild(frame);
const child = frame.contentWindow;
console.log(loads.join(","), child !== window, child === frame.contentWindow, window.length);
console.log(child.parent === window, child.top === window, child.window === child, parent === window);
console.log(frame.contentDocument === child.document, child.document.body.localName,
  child.Array !== Array, child.document.createElement("p") instanceof child.HTMLElement);
frame.remove();
console.log(frame.contentWindow, frame.contentDocument, child.parent, child.top, window.length,
  child.document.body.localName);
document.body.appendChild(frame);
console.log(loads.length, frame.contentWindow !== null, frame.contentWindow !== child);

const proxy = document.querySelector("iframe").contentWindow;
let heard = false;
proxy.addEventListener("ping", () => { heard = true; });
proxy.dispatchEvent(new Event("ping"));
const descriptor = Object.getOwnPropertyDescriptor(proxy, "window");
console.log(
  proxy === blankWindow, proxy === window[0], proxy.marker, childSaw, heard,
  Object.prototype.toString.call(proxy), descriptor.value === proxy, seen.join(","));
document.querySelector("iframe").remove();
console.log(blankWindow.parent, blankWindow.marker);

const body = document.body;
console.log(
  body instanceof HTMLBodyElement, Object.prototype.toString.call(body),
  body.onload === window.onload, window.onload.name, window.onclick
);

body.onresize = () => console.log("resized");
console.log(window.onresize === body.onresize);
dispatchEvent(new Event("resize"));

body.setAttribute("onmessage", "console.log('message', this === window)");
dispatchEvent(new Event("message"));
body.removeAttribute("onmessage");
console.log(window.onmessage);

body.setAttribute("onerror", "console.log('error', event, source, lineno, colno, error); return true;");
console.log(window.onerror.length);
window.onerror("boom", "a.js", 1, 2, "thrown");

const elsewhere = document.implementation.createHTMLDocument("").body;
elsewhere.onresize = () => {};
elsewhere.setAttribute("onmessage", "console.log('not this window')");
console.log(elsewhere.onresize, elsewhere.onmessage, window.onmessage);

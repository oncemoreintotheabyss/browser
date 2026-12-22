const outer = document.createElement("iframe");
document.body.appendChild(outer);
const inner = outer.contentDocument.createElement("iframe");
outer.contentDocument.body.appendChild(inner);
const seen = [];
const listen = (window, name) => {
  window.addEventListener("pagehide", (event) => {
    seen.push(`${name} ${event.type} ${event.constructor.name} ${event.persisted} ${event.isTrusted}`);
  });
  window.onunload = (event) => {
    seen.push(`${name} ${event.type} ${window.parent === globalThis}`);
  };
};
listen(outer.contentWindow, "outer");
listen(inner.contentWindow, "inner");
outer.remove();
console.log(seen.join(", "));

function linkElement(name, attributes) {
  const link = document.createElement("link");
  for (const [key, value] of Object.entries(attributes)) link.setAttribute(key, value);
  link.onload = (event) => console.log(`${name} load ${event.isTrusted}`);
  link.onerror = (event) => console.log(`${name} error ${event.isTrusted}`);
  return link;
}

function connect(name, attributes) {
  return document.head.appendChild(linkElement(name, attributes));
}

connect("icon", { rel: "shortcut ICON", href: "icon.png" });
connect("script", { rel: "preload", as: "script", href: "script.js", referrerpolicy: "origin" });
connect("font", { rel: "preload", as: "font", href: "font.woff2", crossorigin: "", integrity: "sha256-abc" });
connect("fetch", { rel: "preload", as: "FETCH", href: "data.json", crossorigin: "use-credentials" });
connect("typed", { rel: "preload", as: "image", href: "typed.png", type: "image/png" });

connect("no-as", { rel: "preload", href: "no-as.js" });
connect("unknown-as", { rel: "preload", as: "document", href: "unknown-as.html" });
connect("empty", { rel: "preload", as: "script", href: "" });
linkElement("detached", { rel: "preload", as: "script", href: "detached.js" });

const mismatched = connect("mismatched", { rel: "preload", as: "style", href: "late.css", type: "text/plain" });
mismatched.type = "text/css";
mismatched.type = "";

const moved = connect("moved", { rel: "preload", as: "track", href: "first.vtt" });
moved.href = "second.vtt";

console.log(`${moved.as} ${linkElement("bad", { as: "nonsense" }).as === ""}`);
console.log(["stylesheet", "icon", "Preload", "nonsense"].map((type) => moved.relList.supports(type)).join());

// Sites load a stylesheet without blocking by turning its preload into it.
const switched = connect("switched", { rel: "preload", as: "style", href: "switched.css" });
switched.onload = () => {
  console.log(`switched load ${switched.rel}`);
  switched.rel = "stylesheet";
};

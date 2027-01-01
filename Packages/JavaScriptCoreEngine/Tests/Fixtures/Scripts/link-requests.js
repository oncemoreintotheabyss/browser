function styleSheetLink(name, attributes) {
  const link = document.createElement("link");
  for (const [key, value] of Object.entries(attributes)) link.setAttribute(key, value);
  link.onload = (event) => console.log(`${name} load ${event.isTrusted}`);
  link.onerror = (event) => console.log(`${name} error ${event.isTrusted}`);
  return link;
}

document.head.appendChild(styleSheetLink("plain", { rel: "stylesheet", href: "plain.css" }));

document.head.appendChild(styleSheetLink("checked", {
  rel: "Alternate  StyleSheet",
  href: "checked.css",
  crossorigin: "anonymous",
  integrity: "sha256-abc",
  referrerpolicy: "no-referrer"
}));

const disabled = styleSheetLink("disabled", { rel: "stylesheet", href: "disabled.css", disabled: "" });
document.head.appendChild(disabled);

styleSheetLink("detached", { rel: "stylesheet", href: "detached.css" });
document.head.appendChild(styleSheetLink("license", { rel: "license", href: "license.html" }));
document.head.appendChild(styleSheetLink("other-type", { rel: "stylesheet", href: "other.css", type: "text/plain" }));
document.head.appendChild(styleSheetLink("empty", { rel: "stylesheet", href: "" }));

disabled.disabled = false;

const later = document.createElement("link");
later.rel = "stylesheet";
later.onerror = (event) => console.log(`later error ${event.isTrusted}`);
document.body.appendChild(later);
later.href = "later.css";

console.log(
  `${later instanceof HTMLLinkElement} ${later.rel} ${later.href} ${disabled.disabled} ` +
  `${disabled.hasAttribute("disabled")}`);

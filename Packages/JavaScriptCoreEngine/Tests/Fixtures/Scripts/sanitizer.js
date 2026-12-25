const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

console.log(JSON.stringify(new Sanitizer().get()), JSON.stringify(new Sanitizer("default").get()));

const configured = new Sanitizer({
  removeAttributes: ["onclick", { name: "href", namespace: "urn:x" }],
  processingInstructions: [{ target: "xml-stylesheet" }, "php"],
  elements: ["div", { name: "a", attributes: ["href"], removeAttributes: [] }],
  dataAttributes: 0,
});
console.log(JSON.stringify(configured.get()));

console.log(
  errorName(() => new Sanitizer({ elements: [], removeElements: [] })),
  errorName(() => new Sanitizer("other")),
  errorName(() => new Sanitizer({ elements: [{}] })),
  errorName(() => new Sanitizer({ elements: "div" })),
  errorName(() => Sanitizer.prototype.get.call({})),
  errorName(() => configured.allowElement()),
);

console.log(
  configured.allowElement({ name: "b", namespace: null, removeAttributes: ["c"] }),
  configured.removeElement("i"),
  configured.replaceElementWithChildren({ name: "span" }),
  configured.allowAttribute({ name: "lang" }),
  configured.removeAttribute("style"),
  configured.allowProcessingInstruction({ target: "t" }),
  configured.removeProcessingInstruction("u"),
  configured.setComments(1),
  configured.setDataAttributes(""),
  configured.setJavascriptURLs(true),
  configured.removeUnsafe(),
);

console.log(Object.keys(Sanitizer.prototype).join(","), Sanitizer.length);

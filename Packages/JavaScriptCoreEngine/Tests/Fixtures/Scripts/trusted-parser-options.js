const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const policy = trustedTypes.createPolicy("allowed", {
  createParserOptions: (options, extra) => ({
    ...options, sanitizer: { removeElements: ["s"] }, runScripts: extra === "run",
  }),
});
const division = document.body.appendChild(document.createElement("div"));
const options = policy.createParserOptions({ runScripts: false }, "run");
console.log(options instanceof TrustedHTMLParserOptions, Object.keys(options).length);

division.setHTMLUnsafe("<s>1</s><b>2</b><script>3</script>", options);
console.log(division.innerHTML);

console.log(
  errorName(() => division.setHTMLUnsafe("<b>x</b>")),
  errorName(() => division.setHTMLUnsafe(trustedTypes.emptyHTML, { runScripts: true })),
  errorName(() => policy.createParserOptions(1)),
  errorName(() => trustedTypes.createPolicy("allowed", {}).createParserOptions()),
  errorName(() => new TrustedHTMLParserOptions()),
  errorName(() => Document.parseHTMLUnsafe(trustedTypes.emptyHTML, { runScripts: true })),
);

trustedTypes.createPolicy("default", {
  createParserOptions: (given, type, sink) => {
    console.log(type, sink, given.runScripts, typeof given.sanitizer);
    if (sink === "Node afterHTMLUnsafe") return null;
    return sink === "Element appendHTMLUnsafe" ? {} : { sanitizer: { removeElements: ["s"] } };
  },
});
division.appendHTMLUnsafe("<i>4</i>", { sanitizer: { removeElements: ["i"] }, runScripts: true });
console.log(division.innerHTML);
console.log(errorName(() => division.firstChild.afterHTMLUnsafe("<u>5</u>")));

const legacy = document.body.appendChild(document.createElement("div"));
legacy.innerHTML = "<s>6</s><b>7</b>";
legacy.insertAdjacentHTML("afterbegin", "<s>8</s><i>8</i>");
legacy.insertAdjacentHTML("afterend", "<s>9</s><i>9</i>");
console.log(legacy.innerHTML, legacy.nextSibling.outerHTML);

legacy.firstChild.outerHTML = "<s>10</s><u>10</u>";
console.log(legacy.innerHTML);
console.log(errorName(() => { document.documentElement.outerHTML = "<p>x</p>"; }));

const contextual = document.createRange();
contextual.selectNodeContents(legacy);
console.log(contextual.createContextualFragment("<s>11</s><i>11</i>").childNodes.length);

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
);

trustedTypes.createPolicy("default", {
  createParserOptions: (given, type, sink) => {
    console.log(type, sink, given.runScripts, typeof given.sanitizer);
    return sink === "Node afterHTMLUnsafe" ? null : {};
  },
});
division.appendHTMLUnsafe("<i>4</i>", { sanitizer: { removeElements: ["i"] }, runScripts: true });
console.log(division.innerHTML);
console.log(errorName(() => division.firstChild.afterHTMLUnsafe("<u>5</u>")));

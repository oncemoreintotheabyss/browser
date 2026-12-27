const namespaces = {
  html: "http://www.w3.org/1999/xhtml",
  math: "http://www.w3.org/1998/Math/MathML",
  svg: "http://www.w3.org/2000/svg",
};
for (const [namespace, localName] of [["html", "div"], ["svg", "svg"], ["math", "mrow"]]) {
  const element = document.createElementNS(namespaces[namespace], localName);
  const initial = element.nonce;
  element.setAttribute("nonce", "x");
  const set = element.nonce;
  element.nonce = "y";
  const copy = element.cloneNode();
  element.removeAttribute("nonce");
  console.log(
    Object.getPrototypeOf(element).constructor.name,
    JSON.stringify(initial),
    set,
    element.getAttribute("nonce"),
    copy.nonce,
    copy.getAttribute("nonce"),
    JSON.stringify(element.nonce)
  );
}
const parsed = document.getElementById("parsed");
const circle = parsed.firstChild.firstChild;
circle.nonce = "changed";
const deep = parsed.cloneNode(true);
console.log(parsed.nonce, deep.nonce, deep.firstChild.firstChild.nonce);
console.log("nonce" in document.createElementNS("urn:other", "a"));

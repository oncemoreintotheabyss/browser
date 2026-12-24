const outer = document.getElementById("outer");
const named = document.getElementById("named");
const list = document.getElementById("list");
const loose = document.createElement("span");
console.log([
  outer.compareDocumentPosition(named), named.compareDocumentPosition(outer),
  outer.compareDocumentPosition(list), list.compareDocumentPosition(outer),
  outer.compareDocumentPosition(outer),
  (outer.compareDocumentPosition(loose) & Node.DOCUMENT_POSITION_DISCONNECTED) !== 0,
  Node.DOCUMENT_POSITION_CONTAINED_BY, document.DOCUMENT_POSITION_IMPLEMENTATION_SPECIFIC,
].join(" "));

const items = document.getElementsByClassName("item");
console.log([
  items[0].isEqualNode(items[1]), items[0].isEqualNode(items[0].cloneNode(true)),
  outer.isEqualNode(null), outer.isEqualNode(list),
].join(" "));

const svg = document.createElementNS("http://www.w3.org/2000/svg", "s:svg");
svg.setAttribute("xmlns:x", "urn:x");
console.log([
  document.documentElement.lookupNamespaceURI(null), svg.lookupNamespaceURI("s"),
  svg.lookupPrefix("http://www.w3.org/2000/svg"), String(document.body.lookupPrefix("urn:none")),
  document.body.isDefaultNamespace("http://www.w3.org/1999/xhtml"), svg.isDefaultNamespace(""),
].join(" "));

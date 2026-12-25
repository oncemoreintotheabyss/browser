const outer = document.getElementById("outer");
const named = document.getElementById("named");
const id = outer.getAttributeNode("id");
const color = outer.getAttributeNode("class");
const loose = document.createAttribute("loose");
const implementationSpecific = Node.DOCUMENT_POSITION_IMPLEMENTATION_SPECIFIC;
console.log([
  id.compareDocumentPosition(color), color.compareDocumentPosition(id),
  outer.compareDocumentPosition(id), id.compareDocumentPosition(outer),
  named.compareDocumentPosition(id), id.compareDocumentPosition(named),
  (loose.compareDocumentPosition(id) & Node.DOCUMENT_POSITION_DISCONNECTED) !== 0,
  ((loose.compareDocumentPosition(id) ^ id.compareDocumentPosition(loose)) & 6) === 6,
  id.compareDocumentPosition(id), implementationSpecific,
].join(" "));

const svg = document.createElementNS("http://www.w3.org/2000/svg", "s:svg");
svg.setAttributeNS("http://www.w3.org/2000/xmlns/", "xmlns:x", "urn:x");
const attribute = svg.getAttributeNode("xmlns:x");
console.log([
  attribute.lookupNamespaceURI("s"), attribute.lookupPrefix("urn:x"),
  attribute.isDefaultNamespace(null), String(loose.lookupNamespaceURI("s")),
].join(" "));

const same = document.createAttribute("id");
same.value = "outer";
console.log([
  id.isEqualNode(same), outer.isEqualNode(id), id.isEqualNode(outer),
  outer.contains(id), id.isEqualNode(null),
].join(" "));

const errors = [];
for (const call of [
  () => outer.appendChild(id), () => outer.insertBefore(loose, null),
  () => outer.replaceChild(loose, named), () => outer.replaceChild(named, loose),
  () => outer.insertBefore(named, loose), () => outer.removeChild(id),
  () => id.appendChild(named), () => outer.appendChild({}),
]) {
  try {
    call();
    errors.push("none");
  } catch (error) {
    errors.push(error.name);
  }
}
console.log(errors.join(" "));

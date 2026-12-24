const implementation = document.implementation;
console.log(`${implementation instanceof DOMImplementation} ${implementation === document.implementation} ${implementation.hasFeature()}`);

const doctype = implementation.createDocumentType("svg", "-//W3C//DTD SVG 1.1//EN", "svg11.dtd");
console.log([doctype.name, doctype.publicId, doctype.systemId, doctype.ownerDocument === document].join(" "));
try {
  implementation.createDocumentType("a b", "", "");
} catch (error) {
  console.log(error.name);
}

const html = implementation.createHTMLDocument("A title");
console.log([
  html.contentType, html.doctype.name, html.documentElement.localName, html.head.localName,
  html.title, html.body.localName, html.childNodes.length,
].join(" "));
console.log(`${implementation.createHTMLDocument().head.childNodes.length}`);

const svg = implementation.createDocument("http://www.w3.org/2000/svg", "svg", doctype);
console.log([
  svg.contentType, svg.firstChild === doctype, svg.documentElement.namespaceURI,
  doctype.ownerDocument === svg,
].join(" "));
const empty = implementation.createDocument(null, null);
console.log(`${empty.contentType} ${empty.childNodes.length}`);

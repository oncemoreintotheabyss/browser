console.log([document.URL, document.documentURI].join(" "));
console.log([document.characterSet, document.charset, document.inputEncoding].join(" "));
console.log(document.contentType);
const doctype = document.doctype;
console.log([
  doctype instanceof DocumentType, doctype === document.firstChild, doctype.name,
  JSON.stringify(doctype.publicId), JSON.stringify(doctype.systemId),
].join(" "));

const parsed = new DOMParser().parseFromString("<p>no doctype</p>", "text/html");
console.log(`${parsed.doctype} ${parsed.contentType}`);

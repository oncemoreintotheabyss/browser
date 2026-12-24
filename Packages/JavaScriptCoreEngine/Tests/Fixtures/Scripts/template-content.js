const template = document.getElementById("template");
const content = template.content;
console.log([
  template instanceof HTMLTemplateElement, content instanceof DocumentFragment,
  template.childNodes.length, content.firstChild.id, template.content === content,
].join(" "));

document.getElementById("main").appendChild(content.cloneNode(true));
console.log([
  document.getElementById("inside") !== null, content.childNodes.length,
  content.ownerDocument === document,
].join(" "));

const made = document.createElement("template");
console.log(`${made.content.childNodes.length} ${made.content.ownerDocument !== document}`);

made.innerHTML = "<b>bold</b>";
console.log(`${made.childNodes.length} ${made.content.firstChild.localName} ${made.innerHTML}`);

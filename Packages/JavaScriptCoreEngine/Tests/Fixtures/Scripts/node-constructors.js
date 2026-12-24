const text = new Text("words");
const empty = new Text();
const comment = new Comment("note");
const fragment = new DocumentFragment();
console.log([
  text instanceof Text, text.data, JSON.stringify(empty.data), text.ownerDocument === document,
  text.parentNode, comment instanceof Comment, comment.data, comment.nodeType,
  fragment instanceof DocumentFragment, fragment.childNodes.length, fragment.ownerDocument === document,
].join(" "));

fragment.appendChild(text);
document.body.appendChild(fragment);
console.log(`${document.body.lastChild === text} ${fragment.childNodes.length}`);

class Note extends Comment {}
const note = new Note("subclassed");
console.log(`${note instanceof Note} ${note.data} ${note.nodeType}`);

const made = new Document();
console.log([
  made instanceof Document, made.contentType, made.childNodes.length, made.ownerDocument,
  made.URL, made.createElement("Mixed").localName,
].join(" "));

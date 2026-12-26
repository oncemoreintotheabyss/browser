const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const fill = () => {
  document.body.innerHTML = `<p id="a">one<em>two</em>three</p><p id="b">four</p>`;
  return [document.getElementById("a"), document.getElementById("b")];
};
const markup = (node) => [...node.childNodes].map((child) => child.outerHTML ?? child.data).join("");

let [a, b] = fill();
const range = document.createRange();
range.setStart(a.querySelector("em").firstChild, 1);
range.setEnd(b.firstChild, 2);
const copy = range.cloneContents();
console.log(copy instanceof DocumentFragment, markup(copy), document.body.innerHTML === markup(document.body));

const extracted = range.extractContents();
console.log(markup(extracted), document.body.innerHTML);
console.log(range.collapsed, range.startContainer === document.body, range.startOffset);

[a, b] = fill();
range.setStart(a.firstChild, 1);
range.setEnd(a.lastChild, 2);
range.deleteContents();
console.log(a.innerHTML, range.startContainer === a, range.startOffset, range.collapsed);

[a, b] = fill();
range.setStart(a, 1);
range.setEnd(a, 2);
const span = document.createElement("span");
range.surroundContents(span);
console.log(a.innerHTML, range.startContainer === a, range.startOffset, range.endOffset);

range.setStart(a.querySelector("em").firstChild, 1);
range.setEnd(a.lastChild, 2);
const partial = errorName(() => range.surroundContents(document.createElement("i")));
range.selectNode(a.lastChild);
console.log(
  partial,
  errorName(() => range.surroundContents(document.createDocumentFragment())),
  errorName(() => range.surroundContents()));

const doctypeRange = document.createRange();
doctypeRange.setStart(document, 0);
doctypeRange.setEnd(document, 1);
console.log(errorName(() => doctypeRange.cloneContents()), errorName(() => doctypeRange.extractContents()));

[a, b] = fill();
const insertion = document.createRange();
insertion.setStart(a.firstChild, 1);
console.log(errorName(() => insertion.insertNode(document.doctype)), a.firstChild.data);

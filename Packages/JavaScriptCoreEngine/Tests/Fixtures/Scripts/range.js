const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

document.body.innerHTML = `<p id="a">one <b>two</b> three</p><p id="b">four</p>`;
const a = document.getElementById("a");
const b = document.getElementById("b");

const range = document.createRange();
console.log(
  String(range), range.startContainer === document, range.startOffset, range.collapsed,
  range instanceof AbstractRange, Range.END_TO_START);

range.setStart(a.firstChild, 2);
range.setEnd(b.firstChild, 3);
console.log(range.toString(), range.commonAncestorContainer === document.body, range.collapsed);

range.selectNodeContents(a);
console.log(range.toString(), range.endOffset);

range.selectNode(b);
console.log(range.startContainer === document.body, range.startOffset, range.endOffset);

const other = new Range();
other.setStart(a, 0);
other.collapse(true);
console.log(
  range.compareBoundaryPoints(Range.START_TO_START, other),
  other.compareBoundaryPoints(Range.END_TO_END, range));

console.log(
  range.comparePoint(a, 0), range.comparePoint(b, 0), range.isPointInRange(b.firstChild, 1),
  range.intersectsNode(a), range.intersectsNode(b));

const clone = range.cloneRange();
clone.setEnd(a, 0);
console.log(clone.collapsed, clone.startContainer === a, range.startOffset);

const fixed = new StaticRange({ startContainer: a, startOffset: 0, endContainer: b, endOffset: 1 });
console.log(String(fixed), fixed.startContainer === a, fixed.endOffset, fixed.collapsed);

const insertion = document.createRange();
insertion.setStart(a.firstChild, 2);
insertion.insertNode(document.createElement("u"));
console.log(a.innerHTML, insertion.endContainer === a, insertion.endOffset, insertion.collapsed);

const inComment = document.createRange();
inComment.setStart(a.appendChild(document.createComment("c")), 0);

console.log(
  errorName(() => inComment.insertNode(document.createElement("u"))),
  errorName(() => range.setStart(a, 9)),
  errorName(() => range.selectNode(document)),
  errorName(() => range.compareBoundaryPoints(9, other)),
  errorName(() => range.comparePoint(document.createElement("i"), 0)),
  errorName(() => new StaticRange({ startContainer: document.doctype, startOffset: 0, endContainer: b, endOffset: 0 })),
);

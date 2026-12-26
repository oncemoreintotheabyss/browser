document.body.innerHTML = `<div id="root"><p>one<b>two</b></p><!--note--><p>three</p><span>four</span></div>`;
const root = document.getElementById("root");
const names = (walker, step) => {
  const visited = [];
  for (let node = walker[step](); node !== null; node = walker[step]()) visited.push(node.nodeName);
  return visited.join(",");
};

const all = document.createTreeWalker(root);
console.log(String(all), all.root === root, all.whatToShow === NodeFilter.SHOW_ALL, all.filter, all.currentNode === root);
console.log(names(all, "nextNode"));
console.log(names(all, "previousNode"), all.currentNode === root);

const elements = document.createTreeWalker(root, NodeFilter.SHOW_ELEMENT);
console.log(elements.firstChild().nodeName, elements.nextSibling().nodeName, elements.lastChild(), elements.nextSibling().nodeName);
console.log(elements.parentNode().nodeName, elements.lastChild().nodeName, elements.previousSibling().nodeName);

const skipParagraphs = document.createTreeWalker(root, NodeFilter.SHOW_ELEMENT, (node) =>
  node.nodeName === "P" ? NodeFilter.FILTER_SKIP : NodeFilter.FILTER_ACCEPT);
const rejectParagraphs = document.createTreeWalker(root, NodeFilter.SHOW_ELEMENT, {
  acceptNode: (node) => (node.nodeName === "P" ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT),
});
console.log(names(skipParagraphs, "nextNode"), names(rejectParagraphs, "nextNode"));

const moved = document.createTreeWalker(root);
moved.currentNode = root.querySelector("b");
console.log(moved.nextNode().nodeName, moved.parentNode().nodeName);

let error = "none";
try {
  moved.currentNode = null;
} catch (caught) {
  error = caught.name;
}
console.log(error);

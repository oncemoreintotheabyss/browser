const outer = document.getElementById("outer");
const names = (iterator, step) => {
  const seen = [];
  for (let node = iterator[step](); node !== null; node = iterator[step]()) {
    seen.push(node.nodeType === 1 ? node.localName : node.nodeType === 3 ? `"${node.data}"` : "#comment");
  }
  return seen.join(" ");
};
const all = document.createNodeIterator(outer);
console.log(names(all, "nextNode"));
console.log(names(all, "previousNode"));
console.log(names(document.createNodeIterator(outer, NodeFilter.SHOW_ELEMENT), "nextNode"));
const skipBold = document.createNodeIterator(outer, NodeFilter.SHOW_ELEMENT, {
  acceptNode(node) {
    return node.localName === "b" ? NodeFilter.FILTER_SKIP : NodeFilter.FILTER_ACCEPT;
  }
});
console.log(names(skipBold, "nextNode"), skipBold.referenceNode.localName, skipBold.pointerBeforeReferenceNode);
const reentrant = document.createNodeIterator(outer, NodeFilter.SHOW_ALL, () => {
  try {
    reentrant.nextNode();
  } catch (error) {
    console.log(error.name);
  }
  return NodeFilter.FILTER_ACCEPT;
});
reentrant.nextNode();
console.log(typeof NodeIterator, NodeFilter.SHOW_ALL, Object.prototype.toString.call(all));

console.log(document.nodeName, document.nodeType, document.documentElement.tagName);
const outer = document.getElementById("outer");
console.log(outer.tagName, outer.localName, outer.id, outer.className, outer.parentNode === document.body);
console.log(outer.firstChild.nodeName, outer.lastChild.nodeType, outer.childNodes.length, outer.children.length);
console.log(outer instanceof Element, outer instanceof HTMLElement, outer instanceof Node, document instanceof Document);
console.log(document.body === document.body, outer.firstChild.textContent, outer.ownerDocument === document);

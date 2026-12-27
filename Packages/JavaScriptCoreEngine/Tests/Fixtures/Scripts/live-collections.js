"use strict";

const list = document.getElementById("list");
const items = list.getElementsByTagName("li");
const byClass = document.getElementsByClassName("item");
const children = list.children;
const childNodes = list.childNodes;
const named = document.getElementsByName("n");
const byNamespace = document.getElementsByTagNameNS("http://www.w3.org/1999/xhtml", "li");
const images = document.images;
console.log(
  items.length, byClass.length, children.length, childNodes.length, named.length, byNamespace.length,
  images.length);

const added = document.createElement("li");
added.className = "item";
added.setAttribute("name", "n");
list.append(added);
document.body.append(document.createElement("img"));
console.log(
  items.length, byClass.length, children.length, childNodes.length, named.length, byNamespace.length,
  images.length, items[2] === added);
console.log(list.children === children, list.childNodes === childNodes, document.images === images);

byClass[0].className = "other";
console.log(byClass.length, byClass[0].textContent);

for (let guard = 0; items.length > 0 && guard < 10; guard += 1) items[0].remove();
console.log(items.length, children.length, childNodes.length);

const snapshot = document.querySelectorAll("li");
list.append(document.createElement("li"));
console.log(snapshot.length, items.length);

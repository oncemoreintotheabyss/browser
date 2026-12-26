"use strict";

const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};
const describe = (descriptor) =>
  descriptor === undefined
    ? "undefined"
    : `${descriptor.writable}/${descriptor.enumerable}/${descriptor.configurable}`;

const list = document.getElementById("list");
const items = list.getElementsByTagName("li");
items[0].id = "first";
const named = list.getElementsByTagName("li");
console.log(
  named.first === named[0], named.item === HTMLCollection.prototype.item, "first" in named,
  named.length, JSON.stringify(Object.keys(named)));
console.log(
  describe(Object.getOwnPropertyDescriptor(named, "1")),
  describe(Object.getOwnPropertyDescriptor(named, "first")),
  describe(Object.getOwnPropertyDescriptor(named, "9")),
  describe(Object.getOwnPropertyDescriptor(named, "unknown")));

const children = list.childNodes;
const symbol = Symbol("mine");
children[symbol] = "kept";
children.custom = "kept";
console.log(
  errorName(() => { children[5] = "x"; }), errorName(() => { children[0] = "x"; }),
  errorName(() => { named.first = "x"; }), children[symbol], children.custom, children[5]);
console.log(
  errorName(() => Object.defineProperty(children, "0", { value: 1 })),
  errorName(() => Object.defineProperty(named, "first", { value: 1 })),
  errorName(() => Object.preventExtensions(children)),
  errorName(() => { delete children[0]; }), children[0] === list.firstChild);

const classes = list.firstChild.classList;
console.log(
  errorName(() => Object.preventExtensions(classes)), errorName(() => { delete classes[0]; }),
  errorName(() => { delete classes[5]; }), classes[0]);

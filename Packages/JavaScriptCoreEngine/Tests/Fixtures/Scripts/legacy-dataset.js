"use strict";

const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const element = document.createElement("div");
const dataset = element.dataset;
const symbol = Symbol("mine");
dataset[symbol] = "kept";
console.log(
  typeof dataset.toString, typeof dataset.hasOwnProperty, dataset[symbol], "toString" in dataset,
  dataset.missing);

console.log(
  errorName(() => Object.defineProperty(dataset, "foo", { get: () => "x" })),
  element.hasAttribute("data-foo"));
Object.defineProperty(dataset, "foo", { value: "foo content", writable: false, enumerable: false });
const descriptor = Object.getOwnPropertyDescriptor(dataset, "foo");
console.log(
  element.getAttribute("data-foo"), descriptor.writable, descriptor.enumerable,
  descriptor.configurable);

dataset.toString = "shadowed";
console.log(dataset.toString, element.getAttribute("data-to-string"));
console.log(errorName(() => Object.preventExtensions(dataset)), JSON.stringify(Object.keys(dataset)));
delete dataset.foo;
console.log(element.hasAttribute("data-foo"));

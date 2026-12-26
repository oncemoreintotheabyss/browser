"use strict";
const errorName = (action) => {
  try {
    action();
    return "none";
  } catch (error) {
    return error.name;
  }
};

// [PutForwards]: through the object's own getter, and a false [[Set]] is not an error.
const div = document.createElement("div");
div.classList = "a b";
const fake = { value: "" };
Object.defineProperty(div, "classList", {
  get() { return fake; },
  set: Object.getOwnPropertyDescriptor(Element.prototype, "classList").set
});
div.classList = "c";
console.log(div.className, fake.value);
const frozen = document.createElement("div");
Object.defineProperty(frozen.classList, "value", { value: "kept", writable: false });
console.log(errorName(() => { frozen.classList = "x"; }), frozen.classList.value);
const nothing = document.createElement("div");
Object.defineProperty(nothing, "classList", {
  get() { return null; },
  set: Object.getOwnPropertyDescriptor(Element.prototype, "classList").set
});
console.log(errorName(() => { nothing.classList = "x"; }));
console.log(Object.getOwnPropertyDescriptor(Element.prototype, "classList").set.name);

// relList on link and form elements.
for (const name of ["link", "form"]) {
  const element = document.createElement(name);
  element.relList = "noreferrer";
  console.log(element.relList instanceof DOMTokenList, element.getAttribute("rel"));
}

// [Replaceable]: an accessor whose setter leaves a data property in its place, or throws
// when it cannot.
const selfDescriptor = Object.getOwnPropertyDescriptor(globalThis, "self");
console.log(typeof selfDescriptor.get, typeof selfDescriptor.set, selfDescriptor.get.name);
globalThis.navigator = 1;
console.log(Object.getOwnPropertyDescriptor(globalThis, "navigator").value);
const lengthSetter = Object.getOwnPropertyDescriptor(globalThis, "length").set;
Object.defineProperty(globalThis, "length", { value: 1, writable: false, configurable: false });
console.log(errorName(() => lengthSetter.call(globalThis, 2)), globalThis.length);

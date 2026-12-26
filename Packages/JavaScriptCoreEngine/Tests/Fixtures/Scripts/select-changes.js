"use strict";

const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const size = document.getElementById("size");
size.value = "s";
console.log(size.selectedIndex, size[0].selected, size[1].selected, size[1].defaultSelected);
size[1].selected = true;
console.log(size.selectedIndex, size[0].selected);
size.selectedIndex = -1;
console.log(size.selectedIndex, JSON.stringify(size.value));
size.selectedIndex = 2;
console.log(size.value);

const extra = new Option("Extra", "x", false, true);
console.log(
  extra.text, extra.value, extra.selected, extra.defaultSelected,
  extra instanceof HTMLOptionElement, Option.prototype === HTMLOptionElement.prototype);
size.add(extra, 0);
console.log(size.length, size.selectedIndex, size[0] === extra, extra.index);
size.remove(0);
console.log(size.length, size.selectedIndex, extra.parentNode);

const last = new Option("Last");
size[4] = last;
console.log(size.length, JSON.stringify(size[3].text), size[4] === last);
size[0] = null;
size.length = 2;
console.log(size.length, size[0].value, size[1].value);
size.options.length = 3;
console.log(size.length, JSON.stringify(size[2].value));

console.log(
  errorName(() => { size[0] = "text"; }), errorName(() => Object.defineProperty(size, "0", { get() {} })),
  JSON.stringify(Object.getOwnPropertyDescriptor(size, "0").writable), JSON.stringify(Object.keys(size)),
  errorName(() => { delete size[0]; }), delete size[9]);

size.setAttribute("multiple", "");
size[0].selected = true;
size[1].selected = true;
console.log(size.type, [...size.selectedOptions].length);
const detached = document.createElement("select");
detached.remove();
console.log(detached.parentNode, errorName(() => detached.add(document.body)));

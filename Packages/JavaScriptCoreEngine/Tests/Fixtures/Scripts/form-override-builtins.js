"use strict";

const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const form = document.getElementById("login");
const shadow = document.createElement("input");
shadow.id = "method";
form.appendChild(shadow);
console.log(form.method === shadow, errorName(() => { form.method = "get"; }));
shadow.remove();
console.log(form.method);

console.log(
  errorName(() => { form[0] = "x"; }), errorName(() => { form[99] = "x"; }),
  errorName(() => { form.username = "x"; }),
  errorName(() => Object.defineProperty(form, "username", { value: 1 })),
  errorName(() => { delete form.username; }), delete form[99],
  errorName(() => Object.preventExtensions(form)));
form.custom = "kept";
console.log(form.custom, "username" in form, 0 in form, 99 in form);

const user = form.username;
user.setAttribute("name", "account");
console.log(form.username === user, form.account === user, form.elements.username);
user.remove();
console.log(form.username, form.account, form.user);

const controls = form.elements;
console.log(
  Object.prototype.toString.call(controls), controls instanceof HTMLCollection,
  controls.namedItem("color").constructor.name, controls.color.length, controls.logo,
  controls.namedItem("logo"), controls.namedItem("notes").localName, controls.length);
form.append(document.createElement("output"));
console.log(controls.length, form.length, controls[6].localName, controls[7].localName);

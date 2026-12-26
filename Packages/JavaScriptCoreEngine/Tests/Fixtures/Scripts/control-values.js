"use strict";

const byId = (id) => document.getElementById(id);
const email = byId("email");
const count = byId("count");
const newsletter = byId("newsletter");
const bio = byId("bio");

console.log(
  email instanceof HTMLInputElement, bio instanceof HTMLTextAreaElement,
  byId("save") instanceof HTMLButtonElement, email.form === byId("profile"));
console.log(email.type, JSON.stringify(email.value), JSON.stringify(email.defaultValue));
console.log(count.type, JSON.stringify(count.value), count.defaultValue);
console.log(newsletter.checked, newsletter.defaultChecked, newsletter.value);
console.log(byId("basic").checked, byId("premium").checked, byId("profile").elements.plan.value);
console.log(byId("token").value, JSON.stringify(byId("upload").value));
console.log(JSON.stringify(bio.value), bio.defaultValue === bio.value, bio.textLength, bio.type);
console.log(byId("save").type, byId("clear").type, byId("nothing").type, byId("nothing").value);

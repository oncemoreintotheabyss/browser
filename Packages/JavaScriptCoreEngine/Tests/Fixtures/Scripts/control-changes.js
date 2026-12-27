"use strict";

const byId = (id) => document.getElementById(id);
const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};
const entries = () => JSON.stringify([...new FormData(byId("profile"))]
  .filter(([, value]) => typeof value === "string").map(([name, value]) => `${name}=${value}`).join("&"));
const email = byId("email");
const newsletter = byId("newsletter");
const bio = byId("bio");

email.value = " bob@example.com\n";
email.setAttribute("value", "x@example.com");
console.log(email.value, email.getAttribute("value"));

newsletter.checked = false;
newsletter.defaultChecked = true;
console.log(newsletter.checked, newsletter.hasAttribute("checked"));

byId("basic").checked = true;
console.log(byId("basic").checked, byId("premium").checked, byId("premium").hasAttribute("checked"));

bio.value = "Bye\r\nnow";
byId("token").value = "t2";
byId("count").value = "12";
console.log(JSON.stringify(bio.value), JSON.stringify(bio.defaultValue), byId("token").getAttribute("value"));
console.log(errorName(() => { byId("upload").value = ""; }), errorName(() => { byId("upload").value = "x"; }));
console.log(entries());

const form = byId("profile");
let cancel = true;
form.addEventListener("reset", (event) => {
  console.log(event.type, event.isTrusted, event.bubbles, event.cancelable);
  if (cancel) event.preventDefault();
});
form.reset();
console.log(email.value, newsletter.checked);
cancel = false;
form.reset();
console.log(email.value, newsletter.checked, byId("basic").checked, byId("premium").checked);
console.log(JSON.stringify(bio.value), JSON.stringify(byId("count").value), byId("token").value);

email.value = "changed";
byId("clear").click();
console.log(email.value);

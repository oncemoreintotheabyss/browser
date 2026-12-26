const form = document.getElementById("login");
console.log(
  form.length, form.elements.length, form[0].id, form[7].getAttribute("name"), form[8],
  form.elements === form.elements, document.getElementById("empty").length);
console.log(
  form.username === form[0], form.user === form[0], form.notes === form[7],
  form.logo.localName, form.picture, form.submit === form[6]);
console.log(form.color.constructor.name, form.color.length, form.color.value);
console.log(JSON.stringify(Object.keys(form)));
console.log(
  JSON.stringify(Object.getOwnPropertyNames(form)),
  JSON.stringify(Object.getOwnPropertyDescriptor(form, "username").enumerable),
  JSON.stringify(Object.getOwnPropertyDescriptor(form, "0").enumerable));
console.log(form.method, form.enctype, form.encoding, form.target, form.name, form.noValidate,
  form.autocomplete, JSON.stringify(form.acceptCharset));
form.color.value = "red";
console.log(
  form.color.value, form.color[0].checked, form.color[1].checked, form.color[1].hasAttribute("checked"));

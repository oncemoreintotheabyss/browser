document.body.innerHTML = `
  <form id="order">
    <input name="text" value="one\ntwo">
    <input type="checkbox" name="checked" checked>
    <input type="checkbox" name="unchecked" value="no">
    <input type="radio" name="radio" value="picked" checked>
    <input name="disabled" value="no" disabled>
    <fieldset disabled><legend><input name="in-legend" value="yes"></legend><input name="in-fieldset"></fieldset>
    <input type="number" name="number" value="1e3x">
    <input type="color" name="color" value="#ABCDEF">
    <input type="submit" id="go" name="go" value="Go">
    <button id="other" name="other" value="Other">Other</button>
    <button type="button" id="plain" name="plain">Plain</button>
    <select name="single"><option>first</option><option value="2">second</option></select>
    <select name="many" multiple><option selected>a</option><option>b</option><option selected value="c">C</option></select>
    <textarea name="notes" dirname="notes.dir">line\r\nbreak</textarea>
    <datalist><input name="in-datalist"></datalist>
    <input name="">
    <input type="image" id="map" name="map">
    <input type="file" name="upload">
  </form>
  <input name="outside" value="by attribute" form="order">
  <form id="empty"></form>`;
const form = document.getElementById("order");
const show = (data) => [...data].map(([name, value]) => `${name}=${typeof value === "string" ? value : value.name + value.type}`).join("|");
console.log(show(new FormData(form)));
const byID = (id) => document.getElementById(id);
console.log(show(new FormData(form, byID("go"))));
console.log(show(new FormData(form, byID("map"))));
const errors = [];
for (const attempt of [
  () => new FormData(form, byID("plain")),
  () => new FormData(byID("empty"), byID("other")),
  () => new FormData({}),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.name);
  }
}
console.log(errors.join(" "), [...new FormData(document.getElementById("empty"), null)].length);

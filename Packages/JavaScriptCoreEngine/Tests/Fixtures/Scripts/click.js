document.body.innerHTML = `
  <form id="order"><input name="kept" value="yes">
  <input type="image" id="map" name="map"><button id="go" name="go" value="Go"><span id="label">Go</span></button>
  <button id="plain" type="button"></button><button id="off" disabled></button></form>`;
const form = document.getElementById("order");
const byID = (id) => document.getElementById(id);
const seen = [];
document.addEventListener("click", (event) => {
  seen.push(`click:${event.constructor.name}:${event.target.id}:${event.bubbles}:${event.cancelable}:${event.composed}:${event.isTrusted}`);
});
form.addEventListener("submit", (event) => {
  seen.push(`submit:${event.submitter?.id ?? "none"}`);
  if (event.submitter?.id === "go") event.preventDefault();
});
form.addEventListener("formdata", (event) => seen.push(`formdata:${[...event.formData].join("|")}`));
for (const id of ["map", "go", "plain", "off", "label"]) {
  byID(id).click();
  console.log(seen.join(" "));
  seen.length = 0;
}
byID("plain").addEventListener("click", (event) => event.preventDefault());
byID("go").addEventListener("click", (event) => event.preventDefault());
byID("go").click();
console.log(seen.join(" "));

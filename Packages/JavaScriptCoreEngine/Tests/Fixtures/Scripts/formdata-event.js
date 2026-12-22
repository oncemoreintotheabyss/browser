document.body.innerHTML = `<form id="order"><input name="kept" value="yes"></form>`;
const form = document.getElementById("order");
const seen = [];
document.addEventListener("formdata", (event) => seen.push(`document:${event.eventPhase}`));
form.addEventListener("formdata", (event) => {
  seen.push(`${event.constructor.name} ${event.bubbles} ${event.cancelable} ${event.isTrusted}`);
  seen.push(`${[...event.formData].join("|")}`);
  event.formData.append("added", "by listener");
  try {
    new FormData(form);
    seen.push("nested:none");
  } catch (error) {
    seen.push(`nested:${error.name}`);
  }
});
console.log([...new FormData(form)].join("|"));
console.log(seen.join(" / "));
console.log([...new FormData(form)].length);

const made = new FormDataEvent("formdata", { formData: new FormData(), bubbles: true });
console.log(made.formData instanceof FormData, made.bubbles, made.isTrusted, Object.prototype.toString.call(made));
const errors = [];
for (const attempt of [
  () => new FormDataEvent("formdata"),
  () => new FormDataEvent("formdata", {}),
  () => new FormDataEvent("formdata", { formData: {} }),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.name);
  }
}
console.log(errors.join(" "));

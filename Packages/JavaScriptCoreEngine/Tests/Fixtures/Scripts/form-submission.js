document.body.innerHTML = `
  <form id="order"><input name="kept" value="yes"><button id="go" name="go" value="Go"></button>
  <button id="plain" type="button"></button></form>
  <form id="other"><button id="elsewhere"></button></form>`;
const form = document.getElementById("order");
const seen = [];
form.addEventListener("submit", (event) => {
  seen.push(`submit:${event.constructor.name}:${event.submitter?.id ?? "none"}:${event.bubbles}:${event.cancelable}:${event.isTrusted}`);
  if (event.submitter?.id === "go") event.preventDefault();
});
form.addEventListener("formdata", (event) => seen.push(`formdata:${[...event.formData].join("|")}`));

form.submit();
console.log(`${Object.prototype.toString.call(form)} ${seen.join(" ")}`);
seen.length = 0;
form.requestSubmit();
console.log(seen.join(" "));
seen.length = 0;
form.requestSubmit(document.getElementById("go"));
console.log(seen.join(" "));

const errors = [];
for (const attempt of [
  () => form.requestSubmit(document.getElementById("plain")),
  () => form.requestSubmit(document.getElementById("elsewhere")),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.name);
  }
}
const made = new SubmitEvent("submit", { submitter: document.getElementById("go") });
console.log(errors.join(" "), made.submitter.id, new SubmitEvent("submit").submitter);

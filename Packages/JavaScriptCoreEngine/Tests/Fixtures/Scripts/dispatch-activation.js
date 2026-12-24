document.body.innerHTML = `
  <form id="order"><button id="go" name="go" value="Go"><span id="label">Go</span></button>
  <button id="off" disabled></button></form>`;
const form = document.getElementById("order");
const byID = (id) => document.getElementById(id);
const seen = [];
form.addEventListener("submit", (event) => {
  seen.push(`submit:${event.submitter?.id ?? "none"}`);
  event.preventDefault();
});
const click = (init) => new MouseEvent("click", { cancelable: true, ...init });
const report = (name, dispatched) => {
  console.log(name, dispatched, seen.join(" ") || "none");
  seen.length = 0;
};
report("mouse", byID("go").dispatchEvent(click({})));
report("bubbling from a child", byID("label").dispatchEvent(click({ bubbles: true })));
report("not bubbling from a child", byID("label").dispatchEvent(click({})));
report("plain event", byID("go").dispatchEvent(new Event("click", { bubbles: true })));
report("other type", byID("go").dispatchEvent(new MouseEvent("mousedown", { bubbles: true })));
report("disabled", byID("off").dispatchEvent(click({ bubbles: true })));
byID("go").addEventListener("click", (event) => event.preventDefault(), { once: true });
report("canceled", byID("go").dispatchEvent(click({})));

const frame = document.createElement("iframe");
frame.setAttribute("name", "Named");
document.body.appendChild(frame);
const anchor = document.createElement("a");
anchor.setAttribute("href", "dispatched.html");
anchor.setAttribute("target", "Named");
document.body.appendChild(anchor);
anchor.dispatchEvent(click({ bubbles: true }));

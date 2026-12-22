const seen = [];
const named = document.getElementById("named");
const outer = document.getElementById("outer");
const record = (label) => (event) => {
  seen.push(`${label}:${event.eventPhase}:${event.currentTarget === event.target}`);
};
window.addEventListener("ping", record("window capture"), true);
document.addEventListener("ping", record("document bubble"));
outer.addEventListener("ping", record("outer capture"), { capture: true });
outer.addEventListener("ping", record("outer bubble"));
named.addEventListener("ping", record("target"));
named.addEventListener("ping", record("once"), { once: true });
const notDispatched = named.dispatchEvent(new Event("ping", { bubbles: true, cancelable: true }));
console.log(seen.join(", "), notDispatched);

seen.length = 0;
named.dispatchEvent(new Event("ping"));
console.log(seen.join(", "));

outer.addEventListener("stop", (event) => {
  event.stopPropagation();
  event.preventDefault();
  seen.push("stopped");
});
document.addEventListener("stop", () => seen.push("not reached"));
seen.length = 0;
const result = named.dispatchEvent(new CustomEvent("stop", { bubbles: true, cancelable: true, detail: 7 }));
console.log(seen.join(", "), result);

const target = new EventTarget();
target.addEventListener("custom", { handleEvent(event) { console.log("handled", event.type, event.detail); } });
target.dispatchEvent(new CustomEvent("custom", { detail: "x" }));
console.log(named instanceof EventTarget, typeof Event.BUBBLING_PHASE);

const legacy = new Event("before");
legacy.preventDefault();
legacy.initEvent("after", true, true);
console.log("initEvent", legacy.type, legacy.bubbles, legacy.cancelable, legacy.defaultPrevented);

const controller = new AbortController();
const { signal } = controller;
const dependent = AbortSignal.any([signal]);
const seen = [];
signal.onabort = (event) => seen.push(`handler ${event.type}`);
signal.addEventListener("abort", () => seen.push(`listener ${signal.aborted}`));
dependent.addEventListener("abort", () => seen.push("dependent"));
console.log(signal.aborted, signal.reason, String(signal), signal instanceof EventTarget);

controller.abort();
controller.abort("again");
console.log(seen.join(", "), signal.reason.name, dependent.reason === signal.reason);

const reasons = [AbortSignal.abort("why").reason, AbortSignal.any([AbortSignal.abort(1)]).reason];
try {
  AbortSignal.abort("thrown").throwIfAborted();
} catch (error) {
  reasons.push(error);
}
console.log(reasons.join(" "));

const timed = AbortSignal.timeout(5);
timed.onabort = () => console.log("timeout", timed.reason.name);

const errors = [];
for (const attempt of [() => new AbortSignal(), () => AbortSignal.any([{}]), () => AbortSignal.timeout(-1)]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));

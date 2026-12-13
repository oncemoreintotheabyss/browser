const request = new Request("other.html", { method: "post", body: "hi", headers: { "X-A": "1" } });
console.log(request.method, request.url, request.mode, request.referrer,
  request.headers.get("content-type"), request.headers.get("x-a"), String(request));
const copy = request.clone();
request.text().then((text) => console.log("text", text, request.bodyUsed, copy.bodyUsed));

const derived = new Request(copy);
console.log(derived.method, derived.url, copy.bodyUsed);

const errors = [];
for (const attempt of [
  () => new Request("https://user:secret@example.org/"),
  () => new Request("x", { method: "TRACE" }),
  () => new Request("x", { method: "GET", body: "no" }),
  () => new Request("x", { mode: "navigate" }),
  () => new Request("x", { mode: "no-cors", method: "PUT" }),
  () => new Request("x", { cache: "nonsense" }),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));

const redirect = Response.redirect("next.html", 301);
console.log(redirect.status, redirect.headers.get("location"));

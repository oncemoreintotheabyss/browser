const response = new Response("héllo", { status: 201, statusText: "Made", headers: { "X-A": "1" } });
console.log(response.status, response.ok, response.statusText, response.headers.get("content-type"),
  response.headers.get("x-a"), response.bodyUsed, String(response));
response.text().then((text) => console.log("text", text, response.bodyUsed));

const json = Response.json({ a: [1] });
json.json().then((data) => console.log("json", data.a[0], json.headers.get("content-type")));

const empty = new Response();
console.log(empty.body, empty.status, Response.error().type, Response.error().status);

const errors = [];
for (const attempt of [
  () => new Response("", { status: 99 }),
  () => new Response("x", { status: 204 }),
  () => new Response("", { statusText: "\n" }),
  () => Response.error().headers.set("a", "b"),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));

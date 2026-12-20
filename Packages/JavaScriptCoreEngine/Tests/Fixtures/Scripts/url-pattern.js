const pattern = new URLPattern({ pathname: "/books/:id" });
console.log(pattern.protocol, pattern.pathname, pattern.hasRegExpGroups, String(pattern));
console.log(
  pattern.test("https://example.com/books/123"), pattern.test("https://example.com/shelves/1"));

const result = pattern.exec("https://example.com/books/123");
console.log(
  result.inputs.length, result.inputs[0], result.pathname.input, result.pathname.groups.id,
  JSON.stringify(result.protocol));

const relative = new URLPattern("/a/:x?", "https://example.org");
const optional = relative.exec("https://example.org/a").pathname.groups;
console.log(
  relative.hostname, relative.test("/a", "https://example.org"), "x" in optional, optional.x);

const caseless = new URLPattern({ pathname: "/A" }, { ignoreCase: true });
console.log(
  caseless.test({ pathname: "/a" }), new URLPattern({ pathname: "/(\\d+)" }).hasRegExpGroups,
  JSON.stringify(caseless.exec({ pathname: "/a" }).inputs));

const errors = [];
for (const make of [
  () => new URLPattern("(", "https://example.org"),
  () => new URLPattern({ pathname: "/a" }, "https://example.org"),
  () => pattern.exec({ pathname: "/a" }, "https://example.org"),
  () => URLPattern.prototype.test.call({}),
]) {
  try {
    make();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));
console.log(pattern.exec("not a url"), typeof URLPattern);

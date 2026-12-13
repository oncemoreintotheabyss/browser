const headers = new Headers([["B", " two "], ["a", "one"]]);
headers.append("b", "three");
console.log(headers.get("B"), headers.has("a"), headers.get("missing"));
console.log([...headers].map(([name, value]) => `${name}=${value}`).join(" "));

const fromRecord = new Headers({ "X-One": "1" });
fromRecord.set("x-one", "2");
fromRecord.delete("X-ONE");
console.log(fromRecord.has("x-one"), String(fromRecord), Object.prototype.toString.call(fromRecord.keys()));

const errors = [];
for (const attempt of [
  () => new Headers([["only-a-name"]]),
  () => headers.append("bad name", "x"),
  () => headers.get("Ā"),
  () => new Headers(5),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));

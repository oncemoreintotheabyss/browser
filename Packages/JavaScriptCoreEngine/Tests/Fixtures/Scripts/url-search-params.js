const params = new URLSearchParams("?a=1&b=x+y&a=%C3%A9&&c");
console.log(params.size, params.get("a"), params.getAll("a").join(","), params.get("b"),
  JSON.stringify(params.get("c")), params.has("a", "1"), params.has("a", "2"), params.get("z"));

params.append("d", "~ &=é*");
params.delete("a", "1");
params.set("b", "2");
console.log(params.toString(), String(params.entries()));

params.sort();
console.log([...params.keys()].join(","));

const fromPairs = new URLSearchParams([["x", "1"], ["y", "2"]]);
const fromRecord = new URLSearchParams({ p: "q", r: 3 });
console.log(fromPairs.toString(), fromRecord.toString(), String(new URLSearchParams()));

const errors = [];
for (const attempt of [
  () => new URLSearchParams([["only"]]),
  () => new URLSearchParams({ [Symbol("s")]: "v" }),
  () => URLSearchParams.prototype.get.call({}, "a"),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));

const sameKeys = new URLSearchParams({ "\uD835x": "1", xx: "2", "\uD83Dx": "3" });
console.log(JSON.stringify([...sameKeys]));

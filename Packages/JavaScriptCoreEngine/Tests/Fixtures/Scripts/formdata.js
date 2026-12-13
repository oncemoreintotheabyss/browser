const data = new FormData();
data.append("a", "1");
data.append("b", new Blob(["xy"], { type: "text/plain" }));
data.append("a", new File(["z"], "old.txt"), "new.txt");
data.append("c", "\ud800");
console.log(data.get("a"), data.getAll("a").length, data.get("b").name, data.get("b").type,
  data.getAll("a")[1].name, data.get("c") === "�", data.has("b"), data.get("none"));

data.set("a", "2");
data.delete("b");
console.log([...data].map(([name, value]) => `${name}=${value}`).join("&"),
  [...data.keys()].join(","), String(data), String(data.entries()));

const seen = [];
data.forEach((value, name, object) => seen.push(`${name}:${object === data}`));
console.log(seen.join(" "));

const errors = [];
for (const attempt of [
  () => new FormData(document.body),
  () => data.append("x", "y", "file.txt"),
  () => data.append("x"),
  () => FormData.prototype.get.call({}, "a"),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));

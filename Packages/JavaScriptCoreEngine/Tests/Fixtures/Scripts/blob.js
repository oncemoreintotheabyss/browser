const blob = new Blob(["hé", new Uint8Array([33]), new Blob(["\r\n"])], { type: "Text/Plain" });
console.log(blob.size, blob.type, String(blob), blob instanceof Blob);

const native = new Blob(["a\r\nb\rc"], { endings: "native" });
const slice = blob.slice(-3, -1, "X/Y");
Promise.all([blob.text(), native.text(), slice.arrayBuffer(), slice.bytes()]).then(
  ([text, lines, buffer, bytes]) => {
    console.log(JSON.stringify(text), JSON.stringify(lines), slice.type, slice.size,
      new Uint8Array(buffer).join(","), bytes instanceof Uint8Array);
  });

const file = new File(["abc"], "name.txt", { type: "é", lastModified: 42 });
console.log(file.name, file.lastModified, JSON.stringify(file.type), file.size, String(file),
  file instanceof Blob, typeof new File([], "x").lastModified);

const errors = [];
for (const attempt of [
  () => new Blob("abc"),
  () => new Blob([], { endings: "other" }),
  () => new File(["a"]),
  () => Blob.prototype.size,
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "));

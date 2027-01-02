const frame = document.createElement("iframe");
frame.name = "other";
document.body.append(frame);
const other = frame.contentWindow;
name = "own";

const { get, set } = Object.getOwnPropertyDescriptor(window, "name");
const inner = Object.getOwnPropertyDescriptor(other, "name");

console.log(get.call(undefined), get.call(null), get.call(window), get.call(other), inner.get.call(null), inner.get.call(window));

set.call(other, "set");
set.call(null, "mine");
inner.set.call(undefined, "theirs");
console.log(name, other.name);

let conversions = 0;
const value = { toString() { conversions += 1; return "converted"; } };
const errors = [document.all, {}, Object.create(window), new Proxy(window, {}), 5].map((receiver) => {
  const thrown = [() => get.call(receiver), () => set.call(receiver, value)].map((call) => {
    try {
      call();
      return "none";
    } catch (error) {
      return error instanceof TypeError;
    }
  });
  return thrown.join("/");
});
console.log(errors.join(" "), conversions, name);

try {
  inner.get.call({});
} catch (error) {
  console.log(error instanceof other.TypeError);
}

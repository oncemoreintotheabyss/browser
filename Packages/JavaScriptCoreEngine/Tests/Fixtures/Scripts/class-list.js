const outer = document.getElementById("outer");
const list = outer.classList;
console.log(list.length, list[0], list.item(1), list.contains("box"), list.value, String(list));
list.add("third", "box");
list.remove("first");
console.log(outer.className, list.toggle("box"), list.toggle("box", true), list.toggle("x", false));
console.log(list.replace("box", "third"), outer.className, [...list].join(","), list === outer.classList);
outer.classList = "a  b a";
console.log(list.length, list.value, Object.keys(list).join(","), 2 in list);
const errors = [];
for (const call of [() => list.add(""), () => list.add("a b"), () => list.supports("a")]) {
  try { call(); } catch (error) { errors.push(error.name); }
}
console.log(errors.join(","), Object.prototype.toString.call(list));
const bare = document.createElement("span");
bare.classList.remove("x");
console.log(bare.hasAttribute("class"));

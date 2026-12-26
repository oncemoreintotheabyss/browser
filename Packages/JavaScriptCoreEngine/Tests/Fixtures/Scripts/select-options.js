const size = document.getElementById("size");
console.log(
  size.type, size.length, size.options.length, size.selectedIndex, size.value,
  JSON.stringify(size[1].text), size[1].index, size[2].disabled, size.form.id, size.name);
console.log(
  Object.prototype.toString.call(size.options), size.options === size.options,
  size.options.large === size[2], size.namedItem("large") === size[2], size.item(9),
  size.options.selectedIndex);

const toppings = document.getElementById("toppings");
console.log(
  toppings.type, toppings.selectedIndex, toppings.value,
  [...toppings.selectedOptions].map((option) => option.value).join(","), toppings.size,
  toppings.multiple, size.size);

const none = document.getElementById("none");
console.log(none.selectedIndex, none.value, none[1].label, none[0].label, none[1].text);

const colors = document.getElementById("colors");
console.log(colors.options.length, colors.options.red.value, colors.options[1].value);

console.log([...new FormData(document.getElementById("order"))].join(" "));

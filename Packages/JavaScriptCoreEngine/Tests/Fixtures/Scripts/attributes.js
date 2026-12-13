const outer = document.getElementById("outer");
console.log(outer.getAttribute("data-color"), outer.getAttribute("missing"), outer.hasAttribute("class"));
outer.setAttribute("title", "set");
outer.removeAttribute("data-color");
outer.id = "renamed";
console.log(
  outer.getAttribute("title"),
  outer.hasAttribute("data-color"),
  document.getElementById("renamed") === outer,
  outer.getAttributeNames().join(",")
);
try {
  outer.setAttribute("a b", "x");
} catch (error) {
  console.log(error.name, error instanceof DOMException);
}

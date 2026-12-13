const outer = document.getElementById("outer");
console.log(outer.dataset.color, outer.dataset.backgroundColor, "missing" in outer.dataset);
outer.dataset.fooBar = "x";
delete outer.dataset.color;
console.log(
  outer.getAttribute("data-foo-bar"),
  outer.hasAttribute("data-color"),
  Object.keys(outer.dataset).join(",")
);

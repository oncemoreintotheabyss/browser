const outer = document.getElementById("outer");
const style = getComputedStyle(outer);
console.log(
  style.getPropertyValue("color"),
  style.backgroundColor,
  JSON.stringify(style.getPropertyValue("margin"))
);

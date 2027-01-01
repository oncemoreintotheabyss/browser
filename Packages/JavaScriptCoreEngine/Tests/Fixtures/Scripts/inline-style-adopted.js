// A document without a window has no policy, so its elements are checked as they arrive.
document.addEventListener("securitypolicyviolation", (event) => {
  console.log("violation", event.effectiveDirective, event.sample);
});
const other = document.implementation.createHTMLDocument("");
const element = other.createElement("p");
element.setAttribute("style", "color: blocked");
other.body.append(element);
console.log("there", element.style.color);
document.body.append(element);
console.log("here", element.style.color);

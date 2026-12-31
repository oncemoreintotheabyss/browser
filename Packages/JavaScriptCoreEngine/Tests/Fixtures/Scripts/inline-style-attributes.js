// Markup and setAttribute() are checked; the CSSOM is not.
const element = document.createElement("p");
document.body.append(element);
element.setAttribute("style", "color: blocked");
console.log("set", element.style.color);

element.style.color = "blocked too";
console.log("written", element.style.color, element.getAttribute("style"));

const copy = element.cloneNode(true);
document.body.append(copy);
console.log("cloned", copy.style.color);

element.setAttribute("style", "color: blocked");
const blockedCopy = element.cloneNode(true);
document.body.append(blockedCopy);
console.log("blocked", element.style.color, blockedCopy.style.color);

element.removeAttribute("style");
element.setAttribute("style", "color: lime");
console.log("allowed", element.style.color);

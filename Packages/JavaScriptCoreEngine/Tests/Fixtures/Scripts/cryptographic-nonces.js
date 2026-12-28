const element = document.createElement("div");
element.id = "inserted";
element.setAttribute("nonce", "x");
document.body.appendChild(element);
console.log(element.getAttribute("nonce"));

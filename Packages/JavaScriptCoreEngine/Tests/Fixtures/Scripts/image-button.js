const text = document.createElement("input");
text.setAttribute("src", "text.png");

const button = document.createElement("input");
button.setAttribute("type", "IMAGE");
button.onload = (event) => console.log(`load ${event.isTrusted}`);
button.setAttribute("src", "button.png");

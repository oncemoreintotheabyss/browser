const inline = document.createElement("script");
inline.textContent = "window.ranInline = true;";
document.head.appendChild(inline);

const external = document.createElement("script");
external.setAttribute("src", "a.js");
external.addEventListener("load", (event) => console.log(`load ${event.isTrusted}`));
external.addEventListener("error", (event) => console.log(`error ${event.isTrusted}`));
document.body.appendChild(external);
document.body.appendChild(external);

document.getElementById("holder").innerHTML = "<script>window.fromMarkup = true;<\/script>";
const parsed = document.getElementById("parsed");
document.body.appendChild(parsed);
document.body.appendChild(parsed.cloneNode(true));
const fromParser = new DOMParser().parseFromString("<script>1<\/script>", "text/html");
document.body.appendChild(fromParser.querySelector("script"));

const later = document.createElement("script");
later.textContent = "window.later = true;";
const detached = document.createElement("div");
detached.appendChild(later);
document.body.appendChild(detached);

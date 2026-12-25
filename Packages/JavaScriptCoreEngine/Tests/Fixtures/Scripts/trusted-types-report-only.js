const dispositions = [];
document.addEventListener("securitypolicyviolation", (event) => dispositions.push(event.disposition));

const div = document.createElement("div");
div.innerHTML = "<b>plain</b>";
console.log(div.innerHTML, dispositions.pop() ?? "none");
div.setAttribute("onclick", "go()");
console.log(div.getAttribute("onclick"), dispositions.length);

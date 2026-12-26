const guide = document.getElementById("guide");
guide.pathname = "/reference/api.html";
guide.search = "q=links";
guide.hash = "top";
console.log(guide.getAttribute("href"));

guide.host = "docs.example:8443";
guide.protocol = "http";
console.log(guide.href);

guide.port = "";
guide.username = "reader";
console.log(guide.href);

guide.href = "mailto:someone@example.com";
guide.host = "ignored.example";
guide.pathname = "ignored";
console.log(guide.getAttribute("href"));

guide.href = "../index.html";
console.log(guide.getAttribute("href"), guide.href);

const placeholder = document.getElementById("placeholder");
placeholder.pathname = "/nowhere";
placeholder.hash = "nowhere";
console.log(placeholder.hasAttribute("href"));

const broken = document.getElementById("broken");
broken.search = "q";
console.log(broken.getAttribute("href"));

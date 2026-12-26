const base = document.getElementsByTagName("base")[0];
console.log(base instanceof HTMLBaseElement, base.href, JSON.stringify(base.target));

base.href = "https://cdn.example/v2/";
base.target = "_blank";
console.log(base.getAttribute("href"), base.href, base.getAttribute("target"), base.target);
console.log(document.baseURI);

base.href = "https://a b/";
console.log(base.href);

const created = document.createElement("base");
console.log(created.href);

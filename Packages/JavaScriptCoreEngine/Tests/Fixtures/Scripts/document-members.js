console.log(document.readyState, new DOMParser().parseFromString("<p>", "text/html").readyState);
console.log(document.baseURI, document.body.baseURI, document.createElement("p").baseURI);
console.log(document.domain, document.implementation.createHTMLDocument("").domain === "");
document.domain = "example.org";
try { document.implementation.createHTMLDocument("").domain = "example.org"; } catch (error) { console.log(error.name); }
console.log(document.domain);
const forms = document.forms;
console.log(forms instanceof HTMLCollection, forms.length, forms[0].id, forms[1].id);
console.log(document.images.length, document.images[0].id);
console.log(document.links.length, Array.from(document.links, (link) => link.id).join(" "));
document.body.append(document.createElement("img"));
console.log(document.images.length);

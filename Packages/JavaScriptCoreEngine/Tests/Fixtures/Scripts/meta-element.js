const meta = document.createElement("meta");
console.log(meta instanceof HTMLMetaElement, meta.constructor === HTMLMetaElement);

const properties = ["content", "httpEquiv", "media", "name", "scheme"];
console.log(JSON.stringify(properties.map((property) => meta[property])));

meta.content = "img-src 'none'";
meta.httpEquiv = "Content-Security-Policy";
meta.media = "print";
meta.name = "robots";
meta.scheme = "W3CDTF";
console.log(meta.getAttributeNames().join(" "));
console.log(meta.getAttribute("http-equiv"), "|", meta.getAttribute("content"));
console.log(properties.map((property) => meta[property]).join("|"));

meta.setAttribute("name", "viewport");
console.log(meta.name);

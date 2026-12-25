const xhr = new XMLHttpRequest();
xhr.open("GET", "well-formed.xml", false);
xhr.send();
const xml = xhr.responseXML;
console.log([
  xml instanceof Document, xml.documentElement.localName, xml.documentElement.namespaceURI,
  xml.getElementById("first").textContent, xml === xhr.responseXML,
].join(" "));
console.log([xml.contentType, xml.URL, xml.characterSet, xml.defaultView].join(" "));
console.log(String(window.ranXMLScript));

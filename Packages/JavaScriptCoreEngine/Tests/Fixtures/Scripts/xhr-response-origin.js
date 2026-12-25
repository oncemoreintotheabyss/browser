const xhr = new XMLHttpRequest();
xhr.open("GET", "well-formed.xml", false);
xhr.send();
const xml = xhr.responseXML;
console.log(xml.domain, xml.baseURI, xml.readyState);

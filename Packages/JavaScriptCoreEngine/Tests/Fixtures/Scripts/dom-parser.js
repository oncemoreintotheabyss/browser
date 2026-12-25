const parsed = new DOMParser().parseFromString('<div id="x" title="t">hi</div>', "text/html");
console.log(
  parsed instanceof Document,
  parsed !== document,
  parsed.getElementById("x").title,
  parsed.querySelector("div").textContent,
  document.getElementById("x")
);

const xml = new DOMParser().parseFromString('<root xmlns:h="http://www.w3.org/1999/xhtml"><h:script src="a.js"/><item>1</item></root>', "application/xml");
const root = xml.documentElement;
console.log(xml.contentType, root.localName, root.namespaceURI, root.childNodes.length, root.lastChild.textContent);
console.log(xml.getElementsByTagNameNS("http://www.w3.org/1999/xhtml", "script")[0].getAttribute("src"));

const svg = new DOMParser().parseFromString('<svg xmlns="http://www.w3.org/2000/svg"><circle r="1"/></svg>', "image/svg+xml");
console.log(svg.contentType, svg.documentElement.namespaceURI, svg.documentElement.firstChild.localName);
console.log(new DOMParser().parseFromString("<p/>", "text/xml").contentType, new DOMParser().parseFromString('<html xmlns="http://www.w3.org/1999/xhtml"/>', "application/xhtml+xml").contentType);

const broken = new DOMParser().parseFromString("<a><b></a>", "text/xml");
console.log(broken.childNodes.length, broken.documentElement.localName, broken.documentElement.namespaceURI);

try {
  new DOMParser().parseFromString("<a/>", "text/plain");
} catch (error) {
  console.log(error.name);
}

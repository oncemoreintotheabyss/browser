const xlink = "http://www.w3.org/1999/xlink";
const link = document.createElementNS("http://www.w3.org/2000/svg", "a");
link.setAttributeNS(xlink, "xlink:href", "#target");
link.setAttributeNS(null, "fill", "red");
console.log([
  link.getAttributeNS(xlink, "href"), link.getAttribute("xlink:href"), link.getAttributeNS("", "fill"),
  link.hasAttributeNS(xlink, "href"), link.hasAttributeNS(null, "href"), link.getAttributeNS(xlink, "nope"),
].join(" "));

link.setAttributeNS(xlink, "other:href", "#moved");
console.log(`${link.getAttributeNS(xlink, "href")} ${link.getAttributeNames().join(",")}`);
link.removeAttributeNS(xlink, "href");
console.log(`${link.hasAttributeNS(xlink, "href")} ${link.getAttributeNames().join(",")}`);

for (const [namespace, name] of [[null, "a:b"], [xlink, "xmlns:x"], [xlink, "bad name"]]) {
  try {
    link.setAttributeNS(namespace, name, "");
  } catch (error) {
    console.log(error.name);
  }
}

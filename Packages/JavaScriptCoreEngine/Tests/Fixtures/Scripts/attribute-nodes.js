const element = document.createElement("div");
element.setAttribute("id", "first");
element.setAttribute("data-x", "1");
const attributes = element.attributes;
console.log(attributes instanceof NamedNodeMap, attributes === element.attributes, attributes.length);

const id = attributes[0];
console.log(id instanceof Attr, id instanceof Node, id.nodeType, id.name, id.value, id.ownerElement === element);
console.log(id === attributes.item(0), id === element.getAttributeNode("id"), id === attributes.id, attributes["data-x"].value);
console.log(attributes[2], attributes.item(2), attributes.getNamedItem("none"), Object.keys(attributes).join());
console.log([...attributes].map((attribute) => attribute.name + "=" + attribute.value).join(" "));

id.value = "second";
console.log(element.id, id.nodeValue, id.textContent, id.nodeName, id.localName, id.namespaceURI, id.prefix);
console.log(id.ownerDocument === document, id.parentNode, id.specified, id.childNodes.length, id.hasChildNodes());

const created = document.createAttribute("TITLE");
console.log(created.name, created.value, created.ownerElement);
created.value = "hello";
console.log(element.setAttributeNode(created), element.title, created.ownerElement === element);

const replacement = document.createAttribute("title");
replacement.value = "again";
const replaced = element.setAttributeNode(replacement);
console.log(replaced === created, created.ownerElement, created.value, element.title);
try { document.createElement("p").setAttributeNode(replacement); } catch (error) { console.log(error.name); }

const xlink = "http://www.w3.org/1999/xlink";
const namespaced = document.createAttributeNS(xlink, "xlink:href");
namespaced.value = "#a";
element.setAttributeNodeNS(namespaced);
console.log(namespaced.prefix, namespaced.localName, element.getAttributeNS(xlink, "href"), element.getAttributeNodeNS(xlink, "href") === namespaced);

console.log(element.removeAttributeNode(namespaced) === namespaced, namespaced.ownerElement, namespaced.value, attributes.length);
try { element.removeAttributeNode(namespaced); } catch (error) { console.log(error.name); }
console.log(attributes.removeNamedItem("data-x").value, element.hasAttribute("data-x"));
try { attributes.removeNamedItem("data-x"); } catch (error) { console.log(error.name); }
attributes.setNamedItem(namespaced);
console.log(attributes.removeNamedItemNS(xlink, "href") === namespaced, attributes.length);
try { document.createAttribute("a b"); } catch (error) { console.log(error.name); }

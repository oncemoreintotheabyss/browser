const svg = "http://www.w3.org/2000/svg";
const other = document.implementation.createDocument(svg, "svg");
const g = other.rootElement.appendChild(other.createElementNS(svg, "g"));
g.appendChild(other.createElementNS(svg, "circle"));
other.rootElement.appendChild(other.createElementNS(svg, "script")).textContent = "window.mark = 1;";
console.log(other.rootElement.localName, document.rootElement);

const copy = document.importNode(other.rootElement, true);
console.log(copy.ownerDocument === document, copy.childNodes.length, other.rootElement.ownerDocument === other);
console.log(document.importNode(other.rootElement).childNodes.length);
try { document.importNode(other); } catch (error) { console.log(error.name); }

const circles = other.getElementsByTagNameNS(svg, "circle");
console.log(circles.length, other.getElementsByTagNameNS("*", "g").length, other.getElementsByTagNameNS(null, "g").length);
console.log(document.getElementById("outer").getElementsByTagNameNS("http://www.w3.org/1999/xhtml", "*").length);

const group = other.getElementsByTagNameNS(svg, "g")[0];
const adopted = document.adoptNode(group);
console.log(adopted === group, group.ownerDocument === document, group.parentNode, other.rootElement.childNodes.length);
try { document.adoptNode(other); } catch (error) { console.log(error.name); }

window.mark = 0;
document.body.appendChild(document.adoptNode(other.getElementsByTagNameNS(svg, "script")[0]));
document.body.appendChild(copy);
console.log(window.mark);

const instruction = other.createProcessingInstruction("xml-stylesheet", "href='a.css'");
console.log(instruction instanceof ProcessingInstruction, instruction.target, instruction.data, instruction.nodeName);
try { other.createProcessingInstruction("1bad", ""); } catch (error) { console.log(error.name); }
try { other.createProcessingInstruction("ok", "?>"); } catch (error) { console.log(error.name); }

const section = other.createCDATASection("a < b");
console.log(section instanceof CDATASection, section.data, section.nodeName, section.nodeType);
try { document.createCDATASection("x"); } catch (error) { console.log(error.name); }
try { other.createCDATASection("]]>"); } catch (error) { console.log(error.name); }

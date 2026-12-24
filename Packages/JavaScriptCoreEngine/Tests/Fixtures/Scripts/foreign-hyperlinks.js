const frame = document.createElement("iframe");
frame.setAttribute("name", "Named");
document.body.appendChild(frame);
const click = (target) => target.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));

const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
const svgLink = document.createElementNS("http://www.w3.org/2000/svg", "a");
svgLink.setAttribute("href", "svg.html");
svgLink.setAttribute("target", "Named");
const text = document.createElementNS("http://www.w3.org/2000/svg", "text");
text.textContent = "SVG link";
svgLink.appendChild(text);
svg.appendChild(svgLink);
document.body.appendChild(svg);
click(text);

const svgWithoutHref = document.createElementNS("http://www.w3.org/2000/svg", "a");
svgWithoutHref.setAttribute("target", "Named");
svg.appendChild(svgWithoutHref);
click(svgWithoutHref);

const math = document.createElementNS("http://www.w3.org/1998/Math/MathML", "math");
const mathLink = document.createElementNS("http://www.w3.org/1998/Math/MathML", "a");
mathLink.setAttribute("href", "mathml.html");
mathLink.setAttribute("target", "Named");
mathLink.textContent = "MathML link";
math.appendChild(mathLink);
document.body.appendChild(math);
click(mathLink);

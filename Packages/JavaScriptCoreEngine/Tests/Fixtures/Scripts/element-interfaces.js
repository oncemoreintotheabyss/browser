const names = ["http://www.w3.org/2000/svg", "http://www.w3.org/1998/Math/MathML", "urn:other"].map(
  (namespace) => Object.getPrototypeOf(document.createElementNS(namespace, "a")).constructor.name
);
console.log(names.join(" "), SVGElement.prototype instanceof Element, MathMLElement.prototype instanceof Element);

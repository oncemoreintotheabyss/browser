// DOMStringMap: an element's `data-*` attributes by camel-cased name.
// https://html.spec.whatwg.org/multipage/dom.html#domstringmap
(function (native, bindings) {
  "use strict";

  class DOMStringMap {
    constructor() { bindings.illegalConstructor(); }
  }

  const attributeName = (name) => "data-" + name.replace(/[A-Z]/g, (letter) => "-" + letter.toLowerCase());
  const propertyName = (attribute) =>
    attribute.slice(5).replace(/-([a-z])/g, (_, letter) => letter.toUpperCase());
  const isDataAttribute = (attribute) => attribute.startsWith("data-") && !/[A-Z]/.test(attribute);

  function names(element) {
    return element.getAttributeNames().filter(isDataAttribute).map(propertyName);
  }

  // One map per element, as `dataset` returns the same object each time.
  const maps = new WeakMap();

  bindings.dataset = function (element) {
    let map = maps.get(element);
    if (map !== undefined) return map;
    map = new Proxy(Object.create(DOMStringMap.prototype), {
      get(target, name, receiver) {
        if (typeof name !== "string") return Reflect.get(target, name, receiver);
        return element.getAttribute(attributeName(name)) ?? undefined;
      },
      set(target, name, value) {
        if (typeof name !== "string") return false;
        if (/-[a-z]/.test(name)) {
          throw bindings.makeDOMException("SyntaxError", "The name has a hyphen before a lowercase letter.");
        }
        element.setAttribute(attributeName(name), String(value));
        return true;
      },
      deleteProperty(target, name) {
        if (typeof name === "string") element.removeAttribute(attributeName(name));
        return true;
      },
      has(target, name) {
        return typeof name === "string" && element.hasAttribute(attributeName(name));
      },
      ownKeys() { return names(element); },
      getOwnPropertyDescriptor(target, name) {
        if (typeof name !== "string") return undefined;
        const value = element.getAttribute(attributeName(name));
        if (value === null) return undefined;
        return { value, writable: true, enumerable: true, configurable: true };
      },
    });
    maps.set(element, map);
    return map;
  };

  bindings.expose("DOMStringMap", DOMStringMap);
})

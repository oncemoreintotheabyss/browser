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

  // The value of the named property `name`, or null when the element has no such attribute.
  // DOMStringMap is [LegacyOverrideBuiltIns], so a named property hides its prototype's.
  function value(element, name) {
    if (typeof name !== "string") return null;
    return element.getAttribute(attributeName(name));
  }

  // https://html.spec.whatwg.org/multipage/dom.html#dom-domstringmap-setitem
  function setItem(element, name, value) {
    if (/-[a-z]/.test(name)) {
      throw bindings.makeDOMException("SyntaxError", "The name has a hyphen before a lowercase letter.");
    }
    element.setAttribute(attributeName(name), String(value));
  }

  // A legacy platform object with a named getter, setter, and deleter: a string name always
  // goes through the setter, and a symbol is an ordinary property.
  // https://webidl.spec.whatwg.org/#es-legacy-platform-objects
  bindings.dataset = function (element) {
    let map = maps.get(element);
    if (map !== undefined) return map;
    map = new Proxy(Object.create(DOMStringMap.prototype), {
      get(target, name, receiver) {
        return value(element, name) ?? Reflect.get(target, name, receiver);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-set
      set(target, name, assigned, receiver) {
        if (typeof name !== "string") return Reflect.set(target, name, assigned, receiver);
        setItem(element, name, assigned);
        return true;
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-defineownproperty
      defineProperty(target, name, descriptor) {
        if (typeof name !== "string") return Reflect.defineProperty(target, name, descriptor);
        if (!("value" in descriptor) && ("get" in descriptor || "set" in descriptor)) return false;
        setItem(element, name, descriptor.value);
        return true;
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-delete
      deleteProperty(target, name) {
        if (value(element, name) === null) return Reflect.deleteProperty(target, name);
        element.removeAttribute(attributeName(name));
        return true;
      },
      has(target, name) {
        return value(element, name) !== null || Reflect.has(target, name);
      },
      ownKeys(target) { return names(element).concat(Reflect.ownKeys(target)); },
      getOwnPropertyDescriptor(target, name) {
        const found = value(element, name);
        if (found === null) return Reflect.getOwnPropertyDescriptor(target, name);
        return { value: found, writable: true, enumerable: true, configurable: true };
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-preventextensions
      preventExtensions() { return false; },
    });
    maps.set(element, map);
    return map;
  };

  bindings.expose("DOMStringMap", DOMStringMap);
})

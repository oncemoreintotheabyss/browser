// CSSStyleDeclaration, as getComputedStyle() returns it: read-only, its values asked of
// the page's style engine when read.
// https://drafts.csswg.org/cssom/#the-cssstyledeclaration-interface
(function (native, bindings) {
  "use strict";

  const targets = new WeakMap();
  const target = (declaration) => {
    const found = targets.get(declaration);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  };

  const readOnly = () => {
    throw bindings.makeDOMException("NoModificationAllowedError", "The declaration is read-only");
  };

  class CSSStyleDeclaration {
    constructor() { bindings.illegalConstructor(); }

    getPropertyValue(property) {
      const { element, pseudoElement } = target(this);
      const name = String(property);
      const key = name.startsWith("--") ? name : name.toLowerCase();
      return native.computedValue(element, key, pseudoElement);
    }
    getPropertyPriority() { return ""; }
    setProperty() { readOnly(); }
    removeProperty() { readOnly(); }
    get cssText() { return ""; }
  }

  // The property a camel-cased attribute names: `backgroundColor` is `background-color`,
  // `webkitTransform` is `-webkit-transform`, and `cssFloat` is `float`.
  // https://drafts.csswg.org/cssom/#css-property-to-idl-attribute
  function propertyName(attribute) {
    if (attribute === "cssFloat") return "float";
    const dashed = attribute.replace(/[A-Z]/g, (letter) => "-" + letter.toLowerCase());
    return dashed.startsWith("webkit-") ? "-" + dashed : dashed;
  }

  // Named properties (`style.color`, `style.backgroundColor`, `style["background-color"]`)
  // come from a proxy, so every property the style engine knows can be read by name.
  bindings.computedStyle = function (elementHandle, pseudoElement) {
    const declaration = Object.create(CSSStyleDeclaration.prototype);
    targets.set(declaration, { element: elementHandle, pseudoElement });
    const proxy = new Proxy(declaration, {
      get(object, key, receiver) {
        if (typeof key !== "string" || key in object) return Reflect.get(object, key, object);
        return object.getPropertyValue(key.includes("-") ? key : propertyName(key));
      },
      set() { readOnly(); }
    });
    targets.set(proxy, { element: elementHandle, pseudoElement });
    return proxy;
  };

  bindings.expose("CSSStyleDeclaration", CSSStyleDeclaration);
})

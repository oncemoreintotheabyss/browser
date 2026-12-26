// CSSStyleDeclaration, as getComputedStyle() returns it (read-only, its values asked of the
// page's style engine when read) and as an element's `style` (its declarations kept in the
// `style` attribute, parsed and serialized by the page's style engine).
// https://drafts.csswg.org/cssom/#the-cssstyledeclaration-interface
(function (native, bindings) {
  "use strict";

  // Each declaration's target: `{ element, pseudoElement }` for a computed style, and
  // `{ element, inline: true }` for an element's `style`.
  const targets = new WeakMap();
  const target = (declaration) => {
    const found = targets.get(declaration);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  };

  const readOnly = () => {
    throw bindings.makeDOMException("NoModificationAllowedError", "The declaration is read-only");
  };

  // An inline declaration's target; a computed one cannot be changed.
  const writable = (declaration) => {
    const found = target(declaration);
    if (!found.inline) readOnly();
    return found;
  };

  // A property name as the methods take it: custom properties as they are, others in
  // ASCII lowercase.
  const normalized = (property) => {
    const name = String(property);
    return name.startsWith("--") ? name : name.replace(/[A-Z]/g, (letter) => letter.toLowerCase());
  };

  // https://webidl.spec.whatwg.org/#LegacyNullToEmptyString
  const legacyNullToEmpty = (value) => (value === null ? "" : String(value));

  const names = (found) => (found.inline ? native.styleNames(found.element) : []);

  class CSSStyleDeclaration {
    constructor() { bindings.illegalConstructor(); }

    get cssText() {
      const found = target(this);
      return found.inline ? native.styleText(found.element) : "";
    }
    set cssText(value) {
      native.setStyleText(writable(this).element, legacyNullToEmpty(value));
    }
    get length() { return names(target(this)).length; }
    item(index) { return names(target(this))[index >>> 0] ?? ""; }

    getPropertyValue(property) {
      const found = target(this);
      const key = normalized(property);
      if (found.inline) return native.styleValue(found.element, key);
      return native.computedValue(found.element, key, found.pseudoElement);
    }
    getPropertyPriority(property) {
      const found = target(this);
      return found.inline ? native.stylePriority(found.element, normalized(property)) : "";
    }
    setProperty(property, value, priority = "") {
      const { element } = writable(this);
      const key = normalized(property);
      if (!native.isStyleProperty(key)) return;
      const text = legacyNullToEmpty(value);
      if (text === "") {
        native.removeStyleProperty(element, key);
        return;
      }
      const level = legacyNullToEmpty(priority).toLowerCase();
      if (level !== "" && level !== "important") return;
      native.setStyleProperty(element, key, text, level === "important");
    }
    removeProperty(property) {
      return native.removeStyleProperty(writable(this).element, normalized(property));
    }
    get parentRule() { target(this); return null; }
    get cssFloat() { return this.getPropertyValue("float"); }
    set cssFloat(value) { this.setProperty("float", value); }
  }

  // The property a camel-cased attribute names: `backgroundColor` is `background-color`,
  // `webkitTransform` is `-webkit-transform`, and `cssFloat` is `float`.
  // https://drafts.csswg.org/cssom/#css-property-to-idl-attribute
  function propertyName(attribute) {
    if (attribute === "cssFloat") return "float";
    const dashed = attribute.replace(/[A-Z]/g, (letter) => "-" + letter.toLowerCase());
    return dashed.startsWith("webkit-") ? "-" + dashed : dashed;
  }

  // The property a named attribute (`color`, `backgroundColor`, `background-color`) reads,
  // or null for a key that names none. Without the page's style declarations every name is
  // taken to be one, and an unknown one reads as empty.
  function namedProperty(key) {
    if (typeof key !== "string" || key.startsWith("--")) return null;
    const name = key.includes("-") ? key : propertyName(key);
    if (native.hasStyleDeclarations() && !native.isStyleProperty(name)) return null;
    return name;
  }

  const isIndex = (key) => typeof key === "string" && /^(0|[1-9][0-9]*)$/.test(key);

  // Named properties and indices come from a proxy, so every property the style engine
  // knows can be read, and an inline one set, by name.
  function makeDeclaration(found) {
    const declaration = Object.create(CSSStyleDeclaration.prototype);
    targets.set(declaration, found);
    const proxy = new Proxy(declaration, {
      get(object, key) {
        if (key in object) return Reflect.get(object, key, object);
        if (isIndex(key)) return names(found)[Number(key)];
        const name = namedProperty(key);
        return name === null ? undefined : object.getPropertyValue(name);
      },
      set(object, key, value) {
        if (key in object) return Reflect.set(object, key, value, object);
        const name = namedProperty(key);
        if (name === null) return Reflect.set(object, key, value, object);
        object.setProperty(name, value);
        return true;
      },
      has(object, key) {
        if (key in object) return true;
        if (isIndex(key)) return Number(key) < names(found).length;
        return namedProperty(key) !== null;
      }
    });
    targets.set(proxy, found);
    return proxy;
  }

  bindings.computedStyle = function (elementHandle, pseudoElement) {
    return makeDeclaration({ element: elementHandle, pseudoElement });
  };

  bindings.expose("CSSStyleDeclaration", CSSStyleDeclaration);

  if (!native.hasStyleDeclarations()) return;

  // An element's `style`, the same object each time it is asked for.
  // https://drafts.csswg.org/cssom/#dom-elementcssinlinestyle-style
  const inlineStyles = new WeakMap();
  Object.defineProperty(bindings.interfaces.HTMLElement.prototype, "style", {
    get() {
      const element = bindings.handle(this);
      let declaration = inlineStyles.get(this);
      if (declaration === undefined) {
        declaration = makeDeclaration({ element, inline: true });
        inlineStyles.set(this, declaration);
      }
      return declaration;
    },
    // [PutForwards=cssText]
    set: bindings.putForwards("style", "cssText"),
    enumerable: true,
    configurable: true
  });
})

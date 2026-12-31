// HTMLScriptElement: its reflected attributes, and the `load` and `error` events the page fires
// at it through a ScriptElementPreparation. Which scripts run, and fetching them, are the
// page's (DOMBindings+Scripts.swift).
// https://html.spec.whatwg.org/multipage/scripting.html#the-script-element
(function (native, bindings) {
  "use strict";

  // A reflected nullable enumerated attribute, `crossOrigin`: null when it is missing, its
  // keyword otherwise, "anonymous" for an invalid value.
  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#cors-settings-attributes
  function corsSetting(value) {
    if (value === null) return null;
    return value.toLowerCase() === "use-credentials" ? "use-credentials" : "anonymous";
  }

  // `referrerPolicy`: the attribute's value when it is a policy, compared ASCII
  // case-insensitively, or "".
  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#referrer-policy-attributes
  const policies = [
    "no-referrer", "no-referrer-when-downgrade", "same-origin", "origin", "strict-origin",
    "origin-when-cross-origin", "strict-origin-when-cross-origin", "unsafe-url"
  ];

  function reflectString(prototype, property, attribute) {
    Object.defineProperty(prototype, property, {
      get() { return this.getAttribute(attribute) ?? ""; },
      set(value) { this.setAttribute(attribute, String(value)); },
      enumerable: true,
      configurable: true
    });
  }

  function reflectBoolean(prototype, property, attribute) {
    Object.defineProperty(prototype, property, {
      get() { return this.hasAttribute(attribute); },
      set(value) {
        if (value) this.setAttribute(attribute, "");
        else this.removeAttribute(attribute);
      },
      enumerable: true,
      configurable: true
    });
  }

  class HTMLScriptElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    // A reflected URL: the attribute resolved against the document's base URL, or as it is
    // when it does not parse.
    // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#reflecting-content-attributes-in-idl-attributes
    get src() {
      const value = this.getAttribute("src");
      if (value === null) return "";
      return native.parseURL(value, native.documentBaseURL())[0] ?? value;
    }
    set src(value) { this.setAttribute("src", bindings.usvString(value)); }

    // The element's child text content.
    // https://html.spec.whatwg.org/multipage/scripting.html#dom-script-text
    get text() {
      let text = "";
      for (const child of this.childNodes) {
        if (child.nodeType === 3) text += child.data;
      }
      return text;
    }
    set text(value) { this.textContent = String(value); }

    // The inherited members, which are the element's own so that only they are Trusted Types
    // sinks.
    // https://html.spec.whatwg.org/multipage/scripting.html#the-script-element
    get textContent() { return super.textContent; }
    set textContent(value) { super.textContent = value; }
    get innerText() { return super.innerText; }
    set innerText(value) { super.innerText = value; }

    get crossOrigin() { return corsSetting(this.getAttribute("crossorigin")); }
    set crossOrigin(value) {
      if (value === null) this.removeAttribute("crossorigin");
      else this.setAttribute("crossorigin", String(value));
    }

    get referrerPolicy() {
      const value = (this.getAttribute("referrerpolicy") ?? "").toLowerCase();
      return policies.includes(value) ? value : "";
    }
    set referrerPolicy(value) { this.setAttribute("referrerpolicy", String(value)); }
  }
  reflectString(HTMLScriptElement.prototype, "type", "type");
  reflectString(HTMLScriptElement.prototype, "charset", "charset");
  reflectString(HTMLScriptElement.prototype, "integrity", "integrity");
  reflectBoolean(HTMLScriptElement.prototype, "async", "async");
  reflectBoolean(HTMLScriptElement.prototype, "defer", "defer");
  reflectBoolean(HTMLScriptElement.prototype, "noModule", "nomodule");
  bindings.expose("HTMLScriptElement", HTMLScriptElement);

  // Fires `load` or `error` at a script element, as "execute the script element" and the
  // steps for a script that failed to load do.
  // https://html.spec.whatwg.org/multipage/scripting.html#execute-the-script-element
  bindings.fireScriptEvent = function (handle, type) {
    bindings.wrap(handle).dispatchEvent(bindings.trusted(new bindings.interfaces.Event(type)));
  };
})

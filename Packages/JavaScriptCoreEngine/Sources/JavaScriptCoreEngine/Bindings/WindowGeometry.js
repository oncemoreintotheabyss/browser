// The window's geometry, read from the page on each access (DOMBindings+WindowGeometry.swift):
// `innerWidth`, `innerHeight`, `scrollX`, `scrollY` and their `pageXOffset` and `pageYOffset`
// aliases, `screenX`, `screenY` and their `screenLeft` and `screenTop` aliases, `outerWidth`,
// `outerHeight`, `devicePixelRatio`, and `screen`, a `Screen`; all [Replaceable]. Without the
// page's geometry there is no viewport, so each is 0, the ratio 1, and the color depth 24.
// https://drafts.csswg.org/cssom-view/#extensions-to-the-window-interface
(function (native, bindings) {
  "use strict";

  // The page's geometry as the native gives it, by name.
  function geometry() {
    const numbers = native.windowGeometry();
    if (numbers.length === 0) {
      return {
        viewportWidth: 0, viewportHeight: 0, scrollX: 0, scrollY: 0,
        frameLeft: 0, frameTop: 0, frameWidth: 0, frameHeight: 0,
        screenWidth: 0, screenHeight: 0, availableWidth: 0, availableHeight: 0,
        colorDepth: 24, devicePixelRatio: 1
      };
    }
    const [
      viewportWidth, viewportHeight, scrollX, scrollY, frameLeft, frameTop, frameWidth,
      frameHeight, screenWidth, screenHeight, availableWidth, availableHeight, colorDepth,
      devicePixelRatio
    ] = numbers;
    return {
      viewportWidth, viewportHeight, scrollX, scrollY, frameLeft, frameTop, frameWidth,
      frameHeight, screenWidth, screenHeight, availableWidth, availableHeight, colorDepth,
      devicePixelRatio
    };
  }

  // A `long` attribute's value.
  const long = (value) => Math.trunc(value);

  const html = "http://www.w3.org/1999/xhtml";
  const isHTML = (element, localName) =>
    element !== null && element.localName === localName && element.namespaceURI === html;

  // The HTML body element: the root `html` element's first `body` child.
  // https://html.spec.whatwg.org/multipage/dom.html#the-body-element-2
  function bodyElement(root) {
    if (!isHTML(root, "html")) return null;
    for (const child of root.children) {
      if (isHTML(child, "body")) return child;
    }
    return null;
  }

  // The client area of the element that stands for the viewport, the window document's root
  // (or, in quirks mode, its body element), which `clientWidth` and `clientHeight` read
  // (Element.js): the viewport's size with no scrollbar to take off, needing no layout. Null
  // for every other element.
  // https://drafts.csswg.org/cssom-view/#dom-element-clientwidth
  bindings.viewportClientSize = function (element) {
    const document = globalThis.document;
    if (element.ownerDocument !== document) return null;
    const root = document.documentElement;
    const viewportElement = document.compatMode === "BackCompat" ? bodyElement(root) : root;
    if (element !== viewportElement) return null;
    const { viewportWidth, viewportHeight } = geometry();
    return { width: long(viewportWidth), height: long(viewportHeight) };
  };

  // https://drafts.csswg.org/cssom-view/#the-screen-interface
  class Screen {
    constructor() { bindings.illegalConstructor(); }

    get availWidth() { return long(geometry().availableWidth); }
    get availHeight() { return long(geometry().availableHeight); }
    get width() { return long(geometry().screenWidth); }
    get height() { return long(geometry().screenHeight); }
    get colorDepth() { return geometry().colorDepth; }
    get pixelDepth() { return geometry().colorDepth; }
  }
  Object.defineProperty(Screen.prototype, Symbol.toStringTag, { value: "Screen", configurable: true });
  bindings.expose("Screen", Screen);

  const screen = Object.create(Screen.prototype);
  bindings.defineReplaceable("screen", () => screen);

  bindings.defineReplaceable("innerWidth", () => long(geometry().viewportWidth));
  bindings.defineReplaceable("innerHeight", () => long(geometry().viewportHeight));
  bindings.defineReplaceable("scrollX", () => geometry().scrollX);
  bindings.defineReplaceable("pageXOffset", () => geometry().scrollX);
  bindings.defineReplaceable("scrollY", () => geometry().scrollY);
  bindings.defineReplaceable("pageYOffset", () => geometry().scrollY);
  bindings.defineReplaceable("screenX", () => long(geometry().frameLeft));
  bindings.defineReplaceable("screenLeft", () => long(geometry().frameLeft));
  bindings.defineReplaceable("screenY", () => long(geometry().frameTop));
  bindings.defineReplaceable("screenTop", () => long(geometry().frameTop));
  bindings.defineReplaceable("outerWidth", () => long(geometry().frameWidth));
  bindings.defineReplaceable("outerHeight", () => long(geometry().frameHeight));
  bindings.defineReplaceable("devicePixelRatio", () => geometry().devicePixelRatio);
})

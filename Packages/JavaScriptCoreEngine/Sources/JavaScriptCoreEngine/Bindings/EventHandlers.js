// GlobalEventHandlers on HTMLElement, Document, and Window, and WindowEventHandlers on Window:
// each `on<type>` attribute, once set, adds one listener that calls its handler. The
// window's `onerror` keeps its handler for `bindings.reportException`, which calls it with
// the error's five arguments. The body and frameset elements stand in for the window's.
// https://html.spec.whatwg.org/multipage/webappapis.html#globaleventhandlers
// https://html.spec.whatwg.org/multipage/webappapis.html#windoweventhandlers
(function (native, bindings) {
  "use strict";

  const globalTypes = [
    "abort",
    "auxclick",
    "beforeinput",
    "beforematch",
    "beforetoggle",
    "blur",
    "cancel",
    "canplay",
    "canplaythrough",
    "change",
    "click",
    "close",
    "command",
    "contextlost",
    "contextmenu",
    "contextrestored",
    "copy",
    "cuechange",
    "cut",
    "dblclick",
    "drag",
    "dragend",
    "dragenter",
    "dragleave",
    "dragover",
    "dragstart",
    "drop",
    "durationchange",
    "emptied",
    "ended",
    "focus",
    "formdata",
    "input",
    "invalid",
    "keydown",
    "keypress",
    "keyup",
    "load",
    "loadeddata",
    "loadedmetadata",
    "loadstart",
    "mousedown",
    "mouseenter",
    "mouseleave",
    "mousemove",
    "mouseout",
    "mouseover",
    "mouseup",
    "paste",
    "pause",
    "play",
    "playing",
    "progress",
    "ratechange",
    "reset",
    "resize",
    "scroll",
    "scrollend",
    "securitypolicyviolation",
    "seeked",
    "seeking",
    "select",
    "slotchange",
    "stalled",
    "submit",
    "suspend",
    "timeupdate",
    "toggle",
    "volumechange",
    "waiting",
    "webkitanimationend",
    "webkitanimationiteration",
    "webkitanimationstart",
    "webkittransitionend",
    "wheel",
  ];

  const windowTypes = [
    "afterprint",
    "beforeprint",
    "beforeunload",
    "hashchange",
    "languagechange",
    "message",
    "messageerror",
    "offline",
    "online",
    "pagehide",
    "pagereveal",
    "pageshow",
    "pageswap",
    "popstate",
    "rejectionhandled",
    "storage",
    "unhandledrejection",
    "unload",
  ];

  // Every event handler's type, for the names of their content attributes.
  bindings.eventHandlerTypes = [...globalTypes, "error", ...windowTypes];

  // The types of an HTML element's event handlers.
  bindings.elementEventHandlerTypes = [...globalTypes, "error"];

  const isNode = (object) => {
    try {
      bindings.handle(object);
      return true;
    } catch {
      return false;
    }
  };
  const { Document, HTMLElement } = bindings.interfaces;
  const isElement = (object) => isNode(object) && object instanceof HTMLElement;
  const isDocument = (object) => isNode(object) && object instanceof Document;
  // An assignment to `onload` in a script's global scope passes the global object itself,
  // not `globalThis`, its proxy, so the window's handlers accept any `this` and stand for
  // the window.
  const isWindow = () => true;
  const theWindow = () => globalThis;
  const windowTarget = { prototype: globalThis };

  for (const type of [...globalTypes, "error"]) {
    bindings.defineEventHandler(HTMLElement, type, isElement);
    bindings.defineEventHandler(Document, type, isDocument);
  }
  // https://html.spec.whatwg.org/multipage/dom.html#handler-onreadystatechange
  bindings.defineEventHandler(Document, "readystatechange", isDocument);
  for (const type of [...globalTypes, ...windowTypes]) {
    bindings.defineEventHandler(windowTarget, type, isWindow, theWindow);
  }

  // [LegacyTreatNonObjectAsNull] attribute OnErrorEventHandler onerror.
  // https://html.spec.whatwg.org/multipage/webappapis.html#handler-onerror
  // A body's or frameset's `onerror` content attribute gives its text, compiled with the
  // element in scope the first time the handler is asked for.
  // https://html.spec.whatwg.org/multipage/webappapis.html#getting-the-current-value-of-the-event-handler
  const errorParameters = ["event", "source", "lineno", "colno", "error"];
  let errorHandler = null;
  let uncompiledError = null;
  Object.defineProperty(globalThis, "onerror", {
    get() {
      if (uncompiledError !== null) {
        const { element, text } = uncompiledError;
        uncompiledError = null;
        errorHandler = bindings.compileEventHandler(element, "error", text, errorParameters);
      }
      return errorHandler;
    },
    set(value) {
      uncompiledError = null;
      errorHandler = typeof value === "function" || (typeof value === "object" && value !== null) ? value : null;
    },
    enumerable: true,
    configurable: true
  });

  // The window's `onerror` set from the content attribute of `element`, or cleared (`text` null).
  bindings.setWindowErrorText = function (element, text) {
    errorHandler = null;
    uncompiledError = text === null ? null : { element, text };
  };

  // The handlers a body or frameset element stands in for its window with: the window
  // reflecting body element event handler set and WindowEventHandlers.
  // https://html.spec.whatwg.org/multipage/webappapis.html#window-reflecting-body-element-event-handler-set
  const windowReflecting = ["blur", "error", "focus", "load", "resize", "scroll"];
  bindings.windowHandlerTypes = new Set([...windowReflecting, ...windowTypes]);

  // Defines those handlers on the prototype of `constructor`, an element interface, as the
  // window's own when the element's document has a window, and null when it has none.
  // https://html.spec.whatwg.org/multipage/webappapis.html#determining-the-target-of-an-event-handler
  bindings.defineWindowHandlers = function (constructor) {
    const hasWindow = (object) => {
      if (!isNode(object) || !(object instanceof constructor)) throw new TypeError("Illegal invocation");
      return object.ownerDocument.defaultView !== null;
    };
    for (const type of bindings.windowHandlerTypes) {
      const name = `on${type}`;
      const windowHandler = Object.getOwnPropertyDescriptor(globalThis, name);
      const accessors = {
        get [name]() { return hasWindow(this) ? windowHandler.get.call(globalThis) : null; },
        set [name](value) { if (hasWindow(this)) windowHandler.set.call(globalThis, value); },
      };
      Object.defineProperty(constructor.prototype, name, {
        ...Object.getOwnPropertyDescriptor(accessors, name), enumerable: true, configurable: true,
      });
    }
  };
})

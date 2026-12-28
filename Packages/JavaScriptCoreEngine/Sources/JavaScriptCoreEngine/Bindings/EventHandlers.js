// GlobalEventHandlers on HTMLElement, Document, and Window, and WindowEventHandlers on Window:
// each `on<type>` attribute, once set, adds one listener that calls its handler. Content
// attributes (`onclick="..."`) are not compiled. The window's `onerror` keeps its handler
// for `bindings.reportException`, which calls it with the error's five arguments.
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
  for (const type of [...globalTypes, ...windowTypes]) {
    bindings.defineEventHandler(windowTarget, type, isWindow, theWindow);
  }

  // [LegacyTreatNonObjectAsNull] attribute OnErrorEventHandler onerror.
  // https://html.spec.whatwg.org/multipage/webappapis.html#handler-onerror
  let errorHandler = null;
  Object.defineProperty(globalThis, "onerror", {
    get() { return errorHandler; },
    set(value) {
      errorHandler = typeof value === "function" || (typeof value === "object" && value !== null) ? value : null;
    },
    enumerable: true,
    configurable: true
  });
})

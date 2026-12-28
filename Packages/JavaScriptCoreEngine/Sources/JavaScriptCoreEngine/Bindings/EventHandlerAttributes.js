// Event handler content attributes (`onclick="..."`) on HTML elements: an attribute's text is
// its handler's internal raw uncompiled handler, set when the parser or a script sets the
// attribute and compiled when the handler is first asked for, with the element, its form
// owner, and its document in scope. The body's and frameset's attributes for the window's
// handlers set the window's.
// https://html.spec.whatwg.org/multipage/webappapis.html#event-handler-content-attributes
(function (native, bindings) {
  "use strict";

  // The constructor as it is now, before anything a page runs can replace it.
  const FunctionConstructor = Function;
  const { HTMLElement } = bindings.interfaces;
  const elementTypes = new Set(bindings.elementEventHandlerTypes);

  // https://html.spec.whatwg.org/multipage/forms.html#form-associated-element
  const formAssociated = new Set(["button", "fieldset", "img", "input", "object", "output", "select", "textarea"]);

  // Whether the content attribute of `element` for `type` sets its window's handler.
  function isWindowHandler(element, type) {
    const localName = element.localName;
    return (localName === "body" || localName === "frameset") && bindings.windowHandlerTypes.has(type);
  }

  // The attribute's text sets the handler of the event handler's target: the element, or
  // for a body's or frameset's window handler its window, which a document with no window
  // lacks. A text the page's Content Security Policy blocks leaves the handler as it was.
  // https://html.spec.whatwg.org/multipage/webappapis.html#determining-the-target-of-an-event-handler
  function attributeChanged(element, handle, name) {
    if (!name.startsWith("on")) return;
    const type = name.slice(2);
    const forWindow = isWindowHandler(element, type);
    if (!forWindow && !elementTypes.has(type)) return;
    if (forWindow && element.ownerDocument.defaultView === null) return;
    const text = native.getAttribute(handle, name);
    if (text !== null && native.isEventHandlerAttributeBlocked(handle, name, text)) return;
    if (!forWindow) return bindings.setEventHandlerText(element, type, text);
    if (type === "error") return bindings.setWindowErrorText(element, text);
    bindings.setEventHandlerText(globalThis, type, text, element);
  }

  // The attribute change steps, which the native side calls after a script set or removed an
  // attribute whose name starts with "on".
  bindings.eventHandlerAttributeChanged = function (handle, name) {
    const element = bindings.wrap(handle);
    if (element instanceof HTMLElement) attributeChanged(element, handle, name);
  };

  // The parser sets an element's attributes before it has a wrapper, so a new wrapper reads
  // them, before any script can add a listener of its own.
  const makeWrapper = bindings.makeWrapper;
  bindings.makeWrapper = function (prototype, handle) {
    const wrapper = makeWrapper(prototype, handle);
    if (wrapper instanceof HTMLElement) {
      for (const name of native.getAttributeNames(handle)) attributeChanged(wrapper, handle, name);
    }
    return wrapper;
  };

  // The element's form owner, for a form-associated element that has one, or null.
  function formOwnerOf(element) {
    if (!formAssociated.has(element.localName)) return null;
    return bindings.wrap(bindings.formOwner(bindings.handle(element)));
  }

  // Compiles the text of `element`'s content attribute for `type` into its handler, or
  // reports the syntax error and gives null; null too when scripting is disabled for the
  // element's document, which has no window. The window's `onerror` takes the error's five
  // `parameters`; every other handler takes the event.
  // https://html.spec.whatwg.org/multipage/webappapis.html#getting-the-current-value-of-the-event-handler
  bindings.compileEventHandler = function (element, type, body, parameters = ["event"]) {
    const document = element.ownerDocument;
    if (document === null || document.defaultView === null) return null;
    const form = formOwnerOf(element) ?? Object.create(null);
    try {
      // A SyntaxError unless the text is a function body on its own.
      FunctionConstructor(...parameters, body);
      // The scopes come in as `arguments`, so that no name of the wrapper's shadows a global.
      const scoped = FunctionConstructor(
        `with (arguments[0]) with (arguments[1]) with (arguments[2]) return function on${type}(${parameters.join(", ")}) {\n${body}\n};`);
      return scoped(document, form, element);
    } catch (error) {
      bindings.reportException(error);
      return null;
    }
  };
})

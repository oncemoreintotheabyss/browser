// Activation behavior, which dispatch runs for a `click` MouseEvent that was not canceled, at
// the element or its nearest ancestor that has one, and HTMLElement's click(), a synthetic
// `click` at the element. The activation behaviors so far are a hyperlink's, which navigates
// its window, and a submit button's, which submits its form owner (HTMLFormElement.js); an
// image button's selected coordinate is (0, 0), as for any click without a pointer. click()'s
// event is a `MouseEvent` (HTML's is a `PointerEvent`, which is not here yet).
// https://html.spec.whatwg.org/multipage/interaction.html#dom-click
// https://dom.spec.whatwg.org/#eventtarget-activation-behavior
(function (native, bindings) {
  "use strict";

  // The elements whose click() is running: their click in progress flags.
  const clicking = new Set();

  const htmlNamespace = "http://www.w3.org/1999/xhtml";

  // An `a` or `area` element with an `href`, whose activation behavior follows it.
  // https://html.spec.whatwg.org/multipage/links.html#the-a-element:activation-behaviour
  function isHyperlink(handle) {
    const element = bindings.wrap(handle);
    return (element.localName === "a" || element.localName === "area") &&
      element.namespaceURI === htmlNamespace && element.hasAttribute("href");
  }

  // Whether an event's target or ancestor in its path has activation behavior.
  bindings.hasActivationBehavior = function (target) {
    if (bindings.isWindow(target) || !(target instanceof bindings.interfaces.Node)) return false;
    const handle = bindings.handle(target);
    if (native.nodeType(handle) !== 1) return false;
    return bindings.isSubmitButton(handle) || isHyperlink(handle);
  };

  // Whether dispatching the event runs activation behavior: a `click` MouseEvent.
  // https://dom.spec.whatwg.org/#concept-event-dispatch
  bindings.isActivationEvent = (event) =>
    event instanceof bindings.interfaces.MouseEvent && event.type === "click";

  bindings.runActivationBehavior = (target) => activate(bindings.handle(target));

  // Follows a hyperlink: its `href` parsed against the document's base URL navigates the
  // window its `target` chooses. No target, or `_self`, chooses the element's own window,
  // which navigates when it can (an iframe's, or one `open()` opened); a top-level page stays.
  // A name chooses the document's iframe of that name, and `_blank`, or a name no iframe has,
  // a new window. `_parent` and `_top` choose the element's own window. Its `download` is not
  // looked at.
  // https://html.spec.whatwg.org/multipage/links.html#following-hyperlinks-2
  // https://html.spec.whatwg.org/multipage/document-sequences.html#the-rules-for-choosing-a-navigable
  function followHyperlink(element) {
    if (!native.hasURLParsing()) return;
    const parsed = native.parseURL(element.getAttribute("href"), native.documentBaseURL());
    if (parsed.length === 0) return;
    const target = element.getAttribute("target") ?? "";
    const keyword = target.toLowerCase();
    if (["", "_self", "_parent", "_top"].includes(keyword)) {
      native.navigateFrame(parsed[0]);
      return;
    }
    if (keyword !== "_blank" && native.navigateNamedFrame(target, parsed[0])) return;
    native.openWindow(parsed[0]);
  }

  // https://html.spec.whatwg.org/multipage/form-elements.html#the-button-element:activation-behaviour
  // https://html.spec.whatwg.org/multipage/input.html#the-input-element:activation-behaviour
  function activate(handle) {
    if (isHyperlink(handle)) return followHyperlink(bindings.wrap(handle));
    if (bindings.isDisabledFormControl(handle)) return;
    const form = bindings.formOwner(handle);
    if (form !== null) bindings.submitForm(form, handle, false);
  }

  bindings.click = function (element) {
    if (bindings.isDisabledFormControl(element) || clicking.has(element)) return;
    clicking.add(element);
    try {
      const event = new bindings.interfaces.MouseEvent("click", {
        bubbles: true, cancelable: true, composed: true, view: bindings.window
      });
      bindings.wrap(element).dispatchEvent(event);
    } finally {
      clicking.delete(element);
    }
  };
})

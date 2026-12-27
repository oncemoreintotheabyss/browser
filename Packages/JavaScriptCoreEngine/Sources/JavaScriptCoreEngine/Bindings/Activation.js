// Activation behavior, which dispatch runs for a `click` MouseEvent that was not canceled, at
// the element or its nearest ancestor that has one, and HTMLElement's click(), a synthetic
// `click` at the element. The activation behaviors so far are a hyperlink's, which navigates
// its window, a submit button's, which submits its form owner (HTMLFormElement.js), and a
// reset button's, which resets it; an
// image button's selected coordinate is (0, 0), as for any click without a pointer. click()'s
// event is a `MouseEvent` (HTML's is a `PointerEvent`, which is not here yet).
// https://html.spec.whatwg.org/multipage/interaction.html#dom-click
// https://dom.spec.whatwg.org/#eventtarget-activation-behavior
(function (native, bindings) {
  "use strict";

  // The elements whose click() is running: their click in progress flags.
  const clicking = new Set();

  const htmlNamespace = "http://www.w3.org/1999/xhtml";
  const svgNamespace = "http://www.w3.org/2000/svg";
  const mathMLNamespace = "http://www.w3.org/1998/Math/MathML";

  // An element whose activation behavior follows its link: an HTML `a` or `area` with an
  // `href`, an SVG `a` with an `href` or `xlink:href`, or a MathML element with an `href`.
  // https://html.spec.whatwg.org/multipage/links.html#the-a-element:activation-behaviour
  // https://svgwg.org/svg2-draft/linking.html#AElement
  // https://w3c.github.io/mathml-core/#interactions-with-the-host-language
  function isHyperlink(handle) {
    const element = bindings.wrap(handle);
    switch (element.namespaceURI) {
      case htmlNamespace:
        return (element.localName === "a" || element.localName === "area") && element.hasAttribute("href");
      case svgNamespace:
        return element.localName === "a" && linkOf(element) !== null;
      case mathMLNamespace:
        return element.hasAttribute("href");
      default:
        return false;
    }
  }

  // The link an element follows: its `href`, or an SVG `a`'s `xlink:href`.
  const linkOf = (element) => element.getAttribute("href") ??
    (element.namespaceURI === svgNamespace ? element.getAttribute("xlink:href") : null);

  // Whether an event's target or ancestor in its path has activation behavior.
  bindings.hasActivationBehavior = function (target) {
    if (bindings.isWindow(target) || !(target instanceof bindings.interfaces.Node)) return false;
    const handle = bindings.handle(target);
    if (native.nodeType(handle) !== 1) return false;
    return bindings.isSubmitButton(handle) || isResetButton(handle) || bindings.isCheckable(handle) ||
      isHyperlink(handle);
  };

  // Runs the activation target's legacy pre-activation behavior, before the event's
  // listeners, and gives what its activation or canceled activation needs; null for an
  // element without one.
  // https://dom.spec.whatwg.org/#eventtarget-legacy-pre-activation-behavior
  bindings.legacyPreActivation = function (target) {
    const handle = bindings.handle(target);
    return bindings.isCheckable(handle) ? bindings.preActivateCheckable(handle) : null;
  };

  // https://dom.spec.whatwg.org/#eventtarget-legacy-canceled-activation-behavior
  bindings.legacyCanceledActivation = (preActivation) => preActivation?.undo();

  // https://html.spec.whatwg.org/multipage/form-elements.html#attr-button-type-reset
  // https://html.spec.whatwg.org/multipage/input.html#reset-button-state-(type=reset)
  const isResetButton = (handle) => native.namespaceURI(handle) === htmlNamespace &&
    ((native.localName(handle) === "button" && /^reset$/i.test(native.getAttribute(handle, "type") ?? "")) ||
      (native.localName(handle) === "input" && bindings.inputType(handle) === "reset"));

  // Whether dispatching the event runs activation behavior: a `click` MouseEvent.
  // https://dom.spec.whatwg.org/#concept-event-dispatch
  bindings.isActivationEvent = (event) =>
    event instanceof bindings.interfaces.MouseEvent && event.type === "click";

  bindings.runActivationBehavior = function (target, event, preActivation) {
    const handle = bindings.handle(target);
    if (bindings.isCheckable(handle)) bindings.activateCheckable(handle, preActivation);
    else activate(handle);
  };

  // Follows a hyperlink: its `href` parsed against the document's base URL navigates the
  // window its `target` chooses. No target, or `_self`, chooses the element's own window,
  // which navigates when it can (an iframe's, or one `open()` opened); a top-level page stays.
  // A name chooses the document's iframe of that name, and `_blank`, or a name no iframe has,
  // a new window. `_parent` and `_top` choose the element's own window. Its `download` is not
  // looked at. The navigation's request has the element's `referrerpolicy`, or no referrer
  // with `noreferrer`; a new window has no opener with `noopener` or `noreferrer`, or for
  // `_blank` without `opener`.
  // https://html.spec.whatwg.org/multipage/links.html#following-hyperlinks-2
  // https://html.spec.whatwg.org/multipage/document-sequences.html#the-rules-for-choosing-a-navigable
  function followHyperlink(element) {
    if (!native.hasURLParsing()) return;
    const parsed = native.parseURL(linkOf(element), native.documentBaseURL());
    if (parsed.length === 0) return;
    const target = element.getAttribute("target") ?? "";
    const keyword = target.toLowerCase();
    const types = linkTypes(element);
    const referrerPolicy = types.includes("noreferrer") ? "no-referrer" : referrerPolicyOf(element);
    if (["", "_self", "_parent", "_top"].includes(keyword)) {
      native.navigateFrame(parsed[0], referrerPolicy);
      return;
    }
    if (keyword !== "_blank" && native.navigateNamedFrame(target, parsed[0], referrerPolicy)) return;
    native.openWindow(parsed[0], noopener(types, keyword), referrerPolicy);
  }

  // The element's link types: its `rel` attribute's tokens, ASCII lowercase.
  // https://html.spec.whatwg.org/multipage/links.html#linkTypes
  const linkTypes = (element) => (element.getAttribute("rel") ?? "")
    .split(/[\t\n\f\r ]+/).filter((token) => token !== "")
    .map((token) => token.replace(/[A-Z]/g, (letter) => letter.toLowerCase()));

  // https://html.spec.whatwg.org/multipage/links.html#get-an-element's-noopener
  const noopener = (types, keyword) => types.includes("noopener") || types.includes("noreferrer") ||
    (!types.includes("opener") && keyword === "_blank");

  // The element's `referrerpolicy` attribute's state, the empty string when it is missing or
  // invalid.
  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#referrer-policy-attribute
  const policies = [
    "no-referrer", "no-referrer-when-downgrade", "same-origin", "origin", "strict-origin",
    "origin-when-cross-origin", "strict-origin-when-cross-origin", "unsafe-url"
  ];
  function referrerPolicyOf(element) {
    const value = (element.getAttribute("referrerpolicy") ?? "").replace(/[A-Z]/g, (letter) => letter.toLowerCase());
    return policies.includes(value) ? value : "";
  }

  // https://html.spec.whatwg.org/multipage/form-elements.html#the-button-element:activation-behaviour
  // https://html.spec.whatwg.org/multipage/input.html#the-input-element:activation-behaviour
  function activate(handle) {
    if (isHyperlink(handle)) return followHyperlink(bindings.wrap(handle));
    if (bindings.isDisabledFormControl(handle)) return;
    const form = bindings.formOwner(handle);
    if (form === null) return;
    if (isResetButton(handle)) bindings.resetForm(form);
    else bindings.submitForm(form, handle, false);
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

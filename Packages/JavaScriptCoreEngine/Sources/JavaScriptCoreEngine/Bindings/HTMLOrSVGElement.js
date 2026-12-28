// The HTMLOrSVGElement mixin's `nonce`: HTMLElement, SVGElement, and MathMLElement. The IDL
// attribute is the element's [[CryptographicNonce]] slot, not its content attribute: setting
// the `nonce` attribute sets the slot (removing it empties it), setting the IDL attribute
// sets only the slot, and cloning copies it. An element no change has reached, such as one the
// parser made, has the nonce its content attribute holds, until nonce hiding empties the
// attribute (DOMBindings+Nonces.swift).
// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#nonce-attributes
(function (native, bindings) {
  "use strict";

  // [[CryptographicNonce]], for the elements whose slot was set.
  const nonces = new WeakMap();
  // Whether any slot was set, so cloning looks for slots to copy only once one was.
  let hasSlots = false;

  function setSlot(element, value) {
    nonces.set(element, value);
    hasSlots = true;
  }

  class HTMLOrSVGElement {
    get nonce() { return nonces.get(this) ?? this.getAttributeNS(null, "nonce") ?? ""; }
    set nonce(value) { setSlot(this, String(value)); }
  }

  // The attribute change steps.
  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#nonce-attributes
  bindings.nonceAttributeChanged = function (handle) {
    const element = bindings.wrap(handle);
    setSlot(element, element.getAttributeNS(null, "nonce") ?? "");
  };

  // Nonce hiding keeps the slot while the content attribute is emptied: one the parser set
  // is the attribute's value until a change reaches it.
  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#nonce-attributes
  bindings.keepNonce = function (handle) {
    const element = bindings.wrap(handle);
    setSlot(element, nonces.get(element) ?? element.getAttributeNS(null, "nonce") ?? "");
  };

  // The cloning steps, for `copy`, the clone of `node` and of its subtree, if it has one.
  function copySlots(node, copy) {
    if (nonces.has(node)) nonces.set(copy, nonces.get(node));
    let child = node.firstChild;
    let copiedChild = copy.firstChild;
    while (child !== null && copiedChild !== null) {
      copySlots(child, copiedChild);
      child = child.nextSibling;
      copiedChild = copiedChild.nextSibling;
    }
  }

  // The [[CryptographicNonce]] of the element with this handle, or null when it has no
  // wrapper or no change reached its slot. It reads no tree.
  bindings.cryptographicNonce = function (handle) {
    const element = bindings.existingWrapper(handle);
    return element === undefined ? null : (nonces.get(element) ?? null);
  };

  bindings.nonceCloningSteps = function (node, copy) {
    if (hasSlots) copySlots(node, copy);
  };

  bindings.enumerateMembers(HTMLOrSVGElement);
  for (const name of ["HTMLElement", "MathMLElement", "SVGElement"]) {
    bindings.mixin(bindings.interfaces[name], HTMLOrSVGElement);
  }
})

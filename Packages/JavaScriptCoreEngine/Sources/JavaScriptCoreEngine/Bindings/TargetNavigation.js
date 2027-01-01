// Navigating the window an element's `target` chooses, for a hyperlink (Activation.js) and a
// form's submission.
// https://html.spec.whatwg.org/multipage/document-sequences.html#the-rules-for-choosing-a-navigable
(function (native, bindings) {
  "use strict";

  // The element's link types: its `rel` attribute's tokens, ASCII lowercase.
  // https://html.spec.whatwg.org/multipage/links.html#linkTypes
  bindings.linkTypes = (element) => (element.getAttribute("rel") ?? "")
    .split(/[\t\n\f\r ]+/).filter((token) => token !== "")
    .map((token) => token.replace(/[A-Z]/g, (letter) => letter.toLowerCase()));

  // https://html.spec.whatwg.org/multipage/links.html#get-an-element's-noopener
  const noopener = (types, keyword) => types.includes("noopener") || types.includes("noreferrer") ||
    (!types.includes("opener") && keyword === "_blank");

  // Navigates the window `target` chooses for `element` to `url`, a parsed URL, its request
  // with `referrerPolicy`, posting `post`'s type and body when there is one. No target, or `_self`, chooses the element's own window,
  // which navigates when it can (an iframe's, or one `open()` opened); a top-level page stays.
  // A name chooses the document's iframe of that name, and `_blank`, or a name no iframe has,
  // a new window. `_parent` and `_top` choose the element's own window. A new window has no
  // opener with `noopener` or `noreferrer` in the element's `rel`, or for `_blank` without
  // `opener`. The request's client is the element's document, in every case.
  bindings.navigateTarget = function (element, target, url, referrerPolicy, post = null) {
    const navigation = [url, referrerPolicy, post?.type ?? null, post?.body ?? null];
    const keyword = target.toLowerCase();
    if (["", "_self", "_parent", "_top"].includes(keyword)) {
      native.navigateFrame(...navigation, true);
      return;
    }
    if (keyword !== "_blank" && native.navigateNamedFrame(target, ...navigation)) return;
    native.openWindow(noopener(bindings.linkTypes(element), keyword), ...navigation);
  };
})

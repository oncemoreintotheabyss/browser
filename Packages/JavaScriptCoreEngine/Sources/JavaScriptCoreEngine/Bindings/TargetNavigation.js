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
  // with `referrerPolicy`, posting `post`'s type and body when there is one (Navigable.swift
  // chooses it). The window navigates when it can (an iframe's, or one `open()` opened); a
  // top-level page stays. A new window has no opener with `noopener` or `noreferrer` in the
  // element's `rel`, or for `_blank` without `opener`. The request's client is the element's
  // document, in every case.
  bindings.navigateTarget = function (element, target, url, referrerPolicy, post = null) {
    const withoutOpener = noopener(bindings.linkTypes(element), target.toLowerCase());
    native.navigateTarget(
      target, withoutOpener, url, referrerPolicy, post?.type ?? null, post?.body ?? null);
  };
})

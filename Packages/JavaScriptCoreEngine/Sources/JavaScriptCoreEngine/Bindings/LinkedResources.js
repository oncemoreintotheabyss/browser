// The external resources a `link` element links to: when a `link` whose `rel` has one of the
// link types in ResourceLinkTypes.js is connected and has an `href`, the resource is fetched through the page's
// Fetch (DOMBindings+LinkedResources.swift) with the type's destination, and the type says
// which event fires at the element when it is answered.
// https://html.spec.whatwg.org/multipage/semantics.html#fetching-and-processing-a-resource-from-a-link-element
(function (native, bindings) {
  "use strict";

  // The state of the element's `crossorigin` attribute, or null for No CORS.
  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#cors-settings-attributes
  function corsSetting(element) {
    const value = element.getAttribute("crossorigin");
    if (value === null) return null;
    return value.toLowerCase() === "use-credentials" ? "use-credentials" : "anonymous";
  }

  // https://html.spec.whatwg.org/multipage/urls-and-fetching.html#referrer-policy-attributes
  const policies = [
    "no-referrer", "no-referrer-when-downgrade", "same-origin", "origin", "strict-origin",
    "origin-when-cross-origin", "strict-origin-when-cross-origin", "unsafe-url"
  ];

  function referrerPolicy(element) {
    const value = (element.getAttribute("referrerpolicy") ?? "").toLowerCase();
    return policies.includes(value) ? value : "";
  }

  // What `HTMLLinkElement`'s reflected attributes read.
  bindings.linkAttributes = { corsSetting, referrerPolicy };

  function fire(element, type) {
    element.dispatchEvent(bindings.trusted(new bindings.interfaces.Event(type)));
  }

  // Each element's latest fetch for each link type.
  const fetches = new WeakMap();

  function fetchesOf(element) {
    let byType = fetches.get(element);
    if (byType === undefined) {
      byType = new Map();
      fetches.set(element, byType);
    }
    return byType;
  }

  // "Fetch and process the linked resource": the request is a potential CORS request with the
  // element's integrity and referrer policy. An empty `href`, or one that does not parse,
  // fetches nothing.
  // https://html.spec.whatwg.org/multipage/semantics.html#fetching-and-processing-a-resource-from-a-link-element
  function obtain(element, linkType) {
    const byType = fetchesOf(element);
    byType.delete(linkType);
    if (!element.isConnected || !bindings.linkTypes(element).includes(linkType.keyword)) return;
    const destination = linkType.destination(element);
    const written = element.getAttribute("href");
    if (destination === null || written === null || written === "") return;
    const url = native.parseURL(written, native.documentBaseURL())[0];
    if (url === undefined) return;
    const setting = corsSetting(element);
    const fields = [
      url,
      setting === null ? "no-cors" : "cors",
      setting === "anonymous" ? "same-origin" : "include",
      referrerPolicy(element),
      element.getAttribute("integrity") ?? "",
      destination,
      linkType.initiator
    ];
    const current = {};
    byType.set(linkType, current);
    native.fetchLinkedResource(fields, (arrived, isStyleSheet) => {
      const isLatest = byType.get(linkType) === current;
      const event = linkType.event({ arrived, isLatest, isStyleSheet });
      if (event !== null) fire(element, event);
    });
  }

  // Whether a changed attribute fetches the link type again, or for the first time. A `rel`
  // does only when it gains or loses the type's keyword, so that setting it to what it is,
  // as a `load` handler may, does not fetch again and again.
  function needsFetch(element, linkType, attribute) {
    if (linkType.fetchingAttributes.includes(attribute)) return true;
    const wasFetched = fetchesOf(element).has(linkType);
    if (attribute === "rel") return wasFetched !== bindings.linkTypes(element).includes(linkType.keyword);
    return !wasFetched && linkType.enablingAttributes.includes(attribute);
  }

  // The link became connected.
  bindings.linkConnected = function (handle) {
    const element = bindings.wrap(handle);
    for (const linkType of bindings.resourceLinkTypes) obtain(element, linkType);
  };

  bindings.linkAttributeChanged = function (handle, qualifiedName) {
    const element = bindings.wrap(handle);
    if (!element.isConnected) return;
    const name = qualifiedName.toLowerCase();
    for (const linkType of bindings.resourceLinkTypes) {
      if (needsFetch(element, linkType, name)) obtain(element, linkType);
    }
  };
})

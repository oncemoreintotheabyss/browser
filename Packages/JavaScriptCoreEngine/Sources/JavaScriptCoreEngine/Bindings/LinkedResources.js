// The external resources a `link` element links to: when a `link` whose `rel` has one of the
// link types below is connected and has an `href`, the resource is fetched through the page's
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

  // `rel`'s keywords are split on ASCII whitespace and compared ASCII case-insensitively.
  function keywords(element) {
    const rel = element.getAttribute("rel") ?? "";
    return rel.split(/[\t\n\f\r ]+/).map((keyword) => keyword.toLowerCase());
  }

  // A `type` that is present and not empty must name CSS for the sheet to be fetched.
  // https://html.spec.whatwg.org/multipage/links.html#link-type-stylesheet
  function isCSSType(element) {
    const type = element.getAttribute("type");
    if (type === null || type === "") return true;
    return type.split(";")[0].trim().toLowerCase() === "text/css";
  }

  // Each link type: its keyword; the destination its request has for an element, or null when
  // the element's other attributes say not to fetch; the event its answer fires, or null for
  // none; and the attributes whose change fetches it again, while the link is connected.
  const linkTypes = [
    {
      keyword: "stylesheet",
      destination: (element) => element.hasAttribute("disabled") || !isCSSType(element) ? null : "style",
      event: ({ isStyleSheet }) => isStyleSheet ? "load" : "error",
      fetchingAttributes: ["crossorigin", "disabled", "href", "rel", "type"]
    }
  ];

  function fire(element, type) {
    element.dispatchEvent(bindings.trusted(new bindings.interfaces.Event(type)));
  }

  // Each element's latest fetch for each link type: an answer to one that a later one has
  // overtaken does nothing.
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
    if (!element.isConnected || !keywords(element).includes(linkType.keyword)) return;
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
      destination
    ];
    const current = {};
    byType.set(linkType, current);
    native.fetchLinkedResource(fields, (arrived, isStyleSheet) => {
      if (byType.get(linkType) !== current) return;
      const event = linkType.event({ arrived, isStyleSheet });
      if (event !== null) fire(element, event);
    });
  }

  // The link became connected.
  bindings.linkConnected = function (handle) {
    const element = bindings.wrap(handle);
    for (const linkType of linkTypes) obtain(element, linkType);
  };

  bindings.linkAttributeChanged = function (handle, qualifiedName) {
    const element = bindings.wrap(handle);
    if (!element.isConnected) return;
    const name = qualifiedName.toLowerCase();
    for (const linkType of linkTypes) {
      if (linkType.fetchingAttributes.includes(name)) obtain(element, linkType);
    }
  };
})

// The link types whose resources a `link` element fetches. Each has its `rel` keyword;
// `destination`, the destination its request has for an element, or null when the element's
// other attributes say not to fetch; `initiator`, its request's, empty for most; `event`, the
// event an answer fires at the element, or null for none; `fetchingAttributes`, whose change
// fetches it again; and `enablingAttributes`, whose change fetches it if they had kept it
// from being fetched.
// https://html.spec.whatwg.org/multipage/links.html#linkTypes
(function (native, bindings) {
  "use strict";

  // A `type` that is present and not empty must name CSS for the sheet to be fetched.
  // https://html.spec.whatwg.org/multipage/links.html#link-type-stylesheet
  function isCSSType(element) {
    const type = element.getAttribute("type");
    if (type === null || type === "") return true;
    return type.split(";")[0].trim().toLowerCase() === "text/css";
  }

  // https://mimesniff.spec.whatwg.org/#javascript-mime-type
  const javaScriptTypes = [
    "application/ecmascript", "application/javascript", "application/x-ecmascript",
    "application/x-javascript", "text/ecmascript", "text/javascript", "text/javascript1.0",
    "text/javascript1.1", "text/javascript1.2", "text/javascript1.3", "text/javascript1.4",
    "text/javascript1.5", "text/jscript", "text/livescript", "text/x-ecmascript",
    "text/x-javascript"
  ];

  // https://mimesniff.spec.whatwg.org/#font-mime-type
  const fontTypes = [
    "application/font-cff", "application/font-off", "application/font-sfnt",
    "application/font-ttf", "application/font-woff", "application/vnd.ms-fontobject",
    "application/vnd.ms-opentype"
  ];

  // Each preload destination, with whether a MIME type is one of its own.
  // https://html.spec.whatwg.org/multipage/links.html#preload-destination
  const preloadDestinations = new Map([
    ["fetch", () => true],
    ["font", (essence) => essence.startsWith("font/") || fontTypes.includes(essence)],
    ["image", (essence) => essence.startsWith("image/")],
    ["script", (essence) => javaScriptTypes.includes(essence)],
    ["style", (essence) => essence === "text/css"],
    ["track", (essence) => essence === "text/vtt"]
  ]);

  // Whether the element's `type` is one its preload destination takes: any, when it has none.
  // A page without a MIME type parser cannot tell, so every type matches there.
  function matches(element, destination) {
    const type = element.getAttribute("type") ?? "";
    if (type === "" || destination === "fetch" || !native.hasMIMETypeParsing()) return true;
    const mimeType = bindings.extractMIMETypeFromValue(type);
    return mimeType !== null && preloadDestinations.get(destination)(mimeType.essence);
  }

  // The preload destination its `as` names, translated to a request's: `fetch` is the empty
  // one.
  // https://html.spec.whatwg.org/multipage/links.html#translate-a-preload-destination
  function preloadDestination(element) {
    const destination = (element.getAttribute("as") ?? "").toLowerCase();
    if (!preloadDestinations.has(destination) || !matches(element, destination)) return null;
    return destination === "fetch" ? "" : destination;
  }

  // Any response loads the link, whatever its status: only a network error is an error.
  const loadForAnyResponse = ({ arrived }) => arrived ? "load" : "error";

  bindings.resourceLinkTypes = [
    // The standard gives an icon no event. Nothing here shows it: the page's own icon does.
    // https://html.spec.whatwg.org/multipage/links.html#rel-icon
    {
      keyword: "icon",
      destination: () => "image",
      initiator: "",
      event: () => null,
      fetchingAttributes: ["crossorigin", "href"],
      enablingAttributes: []
    },
    // The response is for a later navigation or request, so nothing says what it is for but
    // the initiator.
    // https://html.spec.whatwg.org/multipage/links.html#link-type-prefetch
    {
      keyword: "prefetch",
      destination: () => "",
      initiator: "prefetch",
      event: loadForAnyResponse,
      fetchingAttributes: ["crossorigin", "href"],
      enablingAttributes: []
    },
    // https://html.spec.whatwg.org/multipage/links.html#link-type-preload
    {
      keyword: "preload",
      destination: preloadDestination,
      initiator: "",
      event: loadForAnyResponse,
      fetchingAttributes: ["as", "href"],
      enablingAttributes: ["type"]
    },
    // An answer to a fetch that a later one has overtaken does nothing.
    // https://html.spec.whatwg.org/multipage/links.html#link-type-stylesheet
    {
      keyword: "stylesheet",
      destination: (element) => element.hasAttribute("disabled") || !isCSSType(element) ? null : "style",
      initiator: "",
      event({ isLatest, isStyleSheet }) {
        if (!isLatest) return null;
        return isStyleSheet ? "load" : "error";
      },
      fetchingAttributes: ["crossorigin", "disabled", "href", "type"],
      enablingAttributes: []
    }
  ];
})

# HTMLElements

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

HTML element behaviour that is pure rules over the DOM tree and URLs, from the [HTML Standard](https://html.spec.whatwg.org/): so far `HTMLHyperlinkElementUtils` for `a` and `area`, and the document base URL from `<base>`.
Planned here (the layering decision on #971): reflected attributes, `srcset` and `sizes`, `rel` token lists.

Not here: anything that needs a browsing context, navigation, events, layout, or scripts (that is Document, E16), the node tree itself (DOM), and URL parsing (WebURL).

## Contract

Exposed:

- `HTMLHyperlinkElementUtils`: a value naming one `a` or `area` element, with the mixin's getters (`href(in:)`, `origin(in:)`, `protocol(in:)`, `username(in:)`, `password(in:)`, `host(in:)`, `hostname(in:)`, `port(in:)`, `pathname(in:)`, `search(in:)`, `hash(in:)`) taking the `DOMTree`, the setters (`setHref(_:in:)` and the rest) taking it `inout`, and `url(in:)` for the parsed `WebURL`.
- On `DOMTree`: `baseURL(of:isAllowed:)`, the document base URL of a node's node document; `isAllowed` is its Content Security Policy's `base-uri` answer, which the caller has from WebSecurity's `CSPList.shouldBlockBase(_:)`.

Consumed: the namespaces (`.htmlNamespace` and the rest) from Infra; `DOMTree`, `NodeID`, and `Attribute` from DOM, including the document's URL as a string (`url(of:)`) its encoding's name (`encodingName(of:)`), and its about base URL (`aboutBaseURL(of:)`); `WebURL`, `WebURL.Attributes`, and `WebURL.QueryEncoding` from WebURL; `Encoding` and `StreamingEncoder` from TextEncoding.

## Conformance

web-platform-tests' `url` folder, the files that drive the URL data through `<a>` and `<area>`, ported without JavaScript: `a-element.html` and `a-element-xhtml.xhtml` (`urltestdata.json` and `urltestdata-javascript-only.json` through an `<a>` with a `<base>`), `a-element-origin.html` and its XHTML twin, `url-setters-a-area.window.js` (`setters_tests.json`), and the `<a>` and `<area>` two thirds of `toascii.window.js`.
Each ported page is a `TestPage`: a document at the page's URL with a `<base id=base>`; the XHTML ones are XML documents with type `application/xhtml+xml`.
Each "Loading data…" subtest counts as one pass.

`script/bootstrap` fetches `url` at the commit WebURL pins.
The ratchet runs on ConformanceRunner: expected failures are in `Tests/ExpectedFailures/wpt/url/<upstream file>.txt`, and `CONFORMANCE_RATCHET=record script/test` rewrites them.
Results go to the report as `wpt url a and area`.

How many pass is on [its row on the conformance site](https://oncemoreintotheabyss.github.io/browser/spec/url/wpt-url-a-and-area/).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

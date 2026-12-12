# HTMLElements

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

HTML element behaviour that is pure rules over the DOM tree and URLs, from the [HTML Standard](https://html.spec.whatwg.org/): so far `HTMLHyperlinkElementUtils` for `a` and `area`, and the document base URL from `<base>`. Planned here (the layering decision on #971): reflected attributes, `srcset` and `sizes`, `rel` token lists.

Not here: anything that needs a browsing context, navigation, events, layout, or scripts (that is Document, E16), the node tree itself (DOM), and URL parsing (WebURL).

## Contract

Exposed:

- `HTMLHyperlinkElementUtils`: a value naming one `a` or `area` element, with the mixin's getters (`href(in:)`, `origin(in:)`, `protocol(in:)`, `username(in:)`, `password(in:)`, `host(in:)`, `hostname(in:)`, `port(in:)`, `pathname(in:)`, `search(in:)`, `hash(in:)`) taking the `DOMTree`, the setters (`setHref(_:in:)` and the rest) taking it `inout`, and `url(in:)` for the parsed `WebURL`.
- On `DOMTree`: `baseURL(of:)`, the document base URL of a node's node document.

Consumed: `DOMTree`, `NodeID`, `Attribute`, `Namespace` from DOM, including the document's URL as a string (`url(of:)`) its encoding's name (`encodingName(of:)`), and its about base URL (`aboutBaseURL(of:)`); `WebURL`, `WebURL.Attributes`, and `WebURL.QueryEncoding` from WebURL; `Encoding` and `StreamingEncoder` from TextEncoding.

## Conformance

web-platform-tests' `url` folder, the files that drive the URL data through `<a>` and `<area>`, ported without JavaScript: `a-element.html` and `a-element-xhtml.xhtml` (`urltestdata.json` and `urltestdata-javascript-only.json` through an `<a>` with a `<base>`), `a-element-origin.html` and its XHTML twin, `url-setters-a-area.window.js` (`setters_tests.json`), and the `<a>` and `<area>` two thirds of `toascii.window.js`. Each ported page is a `TestPage`: a document at the page's URL with a `<base id=base>`; the XHTML ones are XML documents with type `application/xhtml+xml`. Each "Loading data…" subtest counts as one pass.

`script/bootstrap` fetches `url` at the commit WebURL pins. Expected failures are in `Tests/ExpectedFailures/<upstream file>.txt`; `HTMLELEMENTS_RECORD_EXPECTED_FAILURES=1 script/test` rewrites them. Results go to the report as `wpt url a and area`.

| Upstream file | Passing | Total |
| --- | ---: | ---: |
| `a-element.html` | 918 | 918 |
| `a-element-xhtml.xhtml` | 917 | 917 |
| `a-element-origin.html` | 430 | 430 |
| `a-element-origin-xhtml.xhtml` | 430 | 430 |
| `url-setters-a-area.window.js` | 569 | 569 |
| `toascii.window.js` (`<a>` and `<area>`) | 522 | 522 |

## Decisions

Newest first. What was chosen, what was rejected, and why.

### The hyperlink's URL is computed on each read

The standard stores an element's URL and sets it again whenever `href`, the node document, or the document base URL changes. Parsing `href` against the base URL on every read gives the same answers with no state to keep in step, and nothing here watches the tree for those changes. Rejected for now: a cache per element, which needs the change log; add one when profiling asks. The base URL is computed the same way, from the first `base` element with an `href` in tree order.

### URLs are parsed in the document's encoding, read from the tree

`href` and the `base` element's `href` are encoding-parsed with the document's encoding name from the DOM, so this package depends on TextEncoding for the encoder that WebURL's `QueryEncoding` wraps. Rejected: making callers pass a `QueryEncoding` to every getter, when the tree already holds the encoding. A name TextEncoding does not know parses as UTF-8. The setters stay UTF-8, as the standard's basic URL parser has no encoding. No wpt file is ported for it: the `encoding/*-encode-href*.html` files are TextEncoding's rows and `url/percent-encoding.window.js` is WebURL's, so running them here would count them twice.

### The fallback base URL reads the about base URL from the tree

For an `about:srcdoc` or `about:blank` document, the fallback base URL is the document's about base URL, which DOM stores as a string and whoever creates the document sets. Rejected: a container or creator passed to every getter, or a protocol naming one, which the standard dropped for the stored about base URL. A `srcdoc` document without one, which the standard asserts cannot happen, falls back to its URL.

### A setter that does not apply leaves `href` alone

The setters run WebURL's `URL` interface setters on the parsed URL and write the whole URL back to `href`, but only when the standard would: without a URL, or when the URL cannot have a username, password, or port (for those three) or has an opaque path (`host`, `hostname`, `pathname`), the attribute is not rewritten, so `getAttribute("href")` keeps what the page wrote.

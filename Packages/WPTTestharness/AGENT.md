# WPTTestharness

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

ConformanceRunner's adapter for web-platform-tests' testharness.js pages (issue 1343): it runs a test page as a browser would, parsed by `DocumentParser`, its scripts run by `PageScripts` in a realm of any `PageScriptEngine` with the DOM bindings reaching the page through a `DocumentHost`, and judged by upstream's own `testharness.js`.
Only the page's JavaScript is borrowed (JavaScriptCore, until the project's engine implements `ScriptEngineInterface`); parsing, the DOM, selectors, and style are ours, so a failure is ours.

A test-time tool: a package with a ratchet depends on it from its test target, as on ConformanceRunner.

A `.any.js` or `.window.js` file runs in a window, in the page the server would wrap it in (`ScriptTestPage`, after wptserve's `any.html` and `window.html` templates: its `META: title` and `META: script` lines, and `self.GLOBAL`); its worker and shadow-realm variants do not.

A `.xht`, `.xhtml`, or `.xml` page is parsed as XML by `DocumentParser`'s `parseXMLDocument` (`PageMarkup`, #1416), with the content type wptserve sends it with (`application/xhtml+xml`, or `application/xml`), and its scripts run as the XML parser reaches them; every other page is parsed as HTML.
An iframe's or popup's document is parsed the same way, by its URL's extension (#2925), whether it was fetched or read from the checkout; a srcdoc document is HTML.
A fetched document's `Content-Type` is not read yet, so a `.py` handler's XML answer is parsed as HTML (#2930).

wptserve's `sub` pipe applies, as the server would, to a page or script whose file name has `.sub.` in it and to a script asked for with `pipe=sub` (`ServerSubstitutions`, issue 1482): `{{host}}`, `{{domains[…]}}`, `{{hosts[…][…]}}`, and `{{ports[…][…]}}`, with the server's usual hosts and ports, and `{{uuid()}}`, a new UUID each time (#2389); other templates stay as they are.
A file also reads its own request (`ServerRequest`, #3876): `{{GET[…]}}` its query's parameters, empty for one that is not there, and `{{location[…]}}` the parts of its URL; and `{{$name:…}}` keeps a value that `{{$name}}` gives for the rest of the file.
In a markup file, and with a bare `pipe=sub`, each value is escaped as HTML.
Of its other pipes, only `header` applies, to what `CheckoutFetcher` and a run without a fetcher serve (`ServerPipes`, #3474).
Its path rewrites apply too: `/resources/WebIDLParser.js`, which every `idlharness` file loads, is read from `/resources/webidl2/lib/webidl2.js` (`PageScriptFiles.rewrites`, issue 1958).

Timers run on a virtual clock (`VirtualTimers`), and the page's `Date.now()`, `new Date()`, and `performance.now()` move with it (`PageClock`); the real time the run waits for the network does not count (`PageClockOffset`), including the moment it yields for an answer after a timer fires.
This package's tests give a run a wall clock they move themselves (`PageWallClock`, #3700), which the page reads and its waits are timed on, so they check the page's clock to the millisecond whatever the machine's load.
While a fetch waits for its answer the clock does not move, but timers already due fire (#2336), and so does a timer due within 10 ms once the page has waited 100 ms of real time for the network while it was next (#2257).

An iframe's `src` or `srcdoc` loads into its window (`PageFrames`, issue 2220): a `src` is fetched through the run's fetcher when it has one, or read from the checkout as the server would serve it (with its substitutions; nothing for a `.py` handler or another site); the document is parsed with its scripts run by `PageScripts` in the window's realm, its own `testharnessreport.js` left out so only the page reports, `DOMContentLoaded` and `load` fire in it, and then the iframe's `load` fires, all as one task of the page's run.
A window that `window.open()` opened loads the same way (issue 2438), its request's destination "document" as its `FrameNavigation` says.
Those windows' documents load in the order their requests went out, whichever answer the network gives first (`PageFetches.fetchInRequestOrder`, #2905), so a page that counts its popups' messages sees the same order on every run.
So do iframes', in an order of their own (#3957), except that an answer waits for the earlier frames' for at most two seconds of real time, so a frame that never answers does not hold the others.
A `srcdoc` document's relative URLs resolve against the page's URL, not its parent's.
Each document's host has the referrer policy of its policy container (#2411): a frame's from its response's `Referrer-Policy` header, that of a document with no response of its own (a srcdoc one, or a `blob:` or `data:` URL's) the navigating document's, and the last valid `<meta name="referrer">` the parser has reached before each script replacing it (`DocumentReferrerPolicy`, `DocumentScripts`); the page's own header policy is the one its caller passes to `run(referrerPolicy:)` (#2413).
A frame's document's `referrer` is the one its navigation's request went out with, as the fetcher answers it (#2414); a srcdoc document's is empty.
That request has the navigation's referrer policy, which a hyperlink sets (#3372).
It also has the blob that the navigation's `blob:` URL named, as an inserted script's request has its `src`'s (#2685); the run's fetcher reads it, so a run without one loads nothing from a `blob:` URL.
A navigation that carries a form's `POSTResource` (#3976) is fetched with `POST`, that body, and its `Content-Type`; a run without a fetcher reads the file, whatever is posted.
The `script` elements a script inserts and the iframes' navigations name their document as their request's client.

A `script` element a script inserts (`PageScriptElements`, #2369) is prepared by `PageScripts`' `InsertedScript`: an inline one runs at once; an external one is fetched through the run's fetcher with destination "script" and its `crossorigin`, `integrity`, and `referrerpolicy` (`ScriptRequest`), or read from the checkout as an iframe's `src` is, then runs and fires `load` as a task; a network error, a status that is not ok, or an empty or unparsable `src` fires `error`.
Without the page's URL parser, no `src` parses, so every external one fires `error`.
An external script in the markup of the page or a frame (`ParserScriptFetches`, #4066) is fetched the same way, when the run has a fetcher and a URL parser, while the parser waits for it; one that cannot be had, or whose `src` is empty, fires `error`, and one that runs fires no `load`.
The harness's own scripts, those under `/resources/` on the document's origin, a script on its host that has the server's substitutions in it, and every markup script of a run without a fetcher are read from the checkout before the parse (`PageScriptFiles`).
A `blob:` URL in the markup is fetched without its blob, so it fails.
Inserted external scripts run in the order their answers come, not in insertion order, and module scripts do not run (#473): an external one fires `error`, so a page waiting on it goes on (#2396).
With the page's URL parser, the page's document and each iframe's have the origin of their URL before their first script runs (#2283), a new opaque one for a `data:` URL or a navigation whose iframe's `sandbox` lacks `allow-same-origin` (#2317), and a `srcdoc` document the page's; without one, each keeps the new opaque origin it was made with.

Not here yet: serving pages (wptserve, issue 1003), so pages that need the server's other substitutions, headers, or other windows do not run; `.svg` pages; `test_driver` commands other than the cookie ones; and the harness's output into the page.

A page's `test_driver` (upstream's `testdriver.js`, #1698) reaches the caller's `TestDriving` through this package's `testdriver-vendor.js`, served in place of upstream's empty one only when the async `run` is given a driver: each command is a marked console line, and its answer runs as a task, a script that settles the command's promise.
It sets `in_automation`, so a command it does not send rejects at once instead of waiting for a person.
It drives only the page's own window: a command for another context rejects.
`click()` and `send_keys()` do not get as far as the driver yet: testdriver.js reads `getClientRects()`, which the DOM does not have (#2684).

## Contract

- `TestharnessPage(path:root:resources:origin:)`: a page by its path in a checkout whose root folder is `root`.
  `resources`, when given, is where `/resources/` is, for pages kept outside a checkout (this package's fixtures).
  `origin` is the origin of the page's URL: `TestharnessPage.origin` (wptserve's HTTP port) by default, or `TestharnessPage.secureOrigin` (its HTTPS port) for a page that needs a secure context.
- `run(engine:selectors:computedStyle:headerRules:urls:urlPatterns:forms:mimeTypes:encodings:base64:styleDeclarations:baseURLs:)` runs it to the harness's completion and returns `TestharnessResults`: the harness status and message, each subtest's name, status, and message, and the exceptions page scripts did not catch.
  `headerRules` and `urls`, when given, are the page's Fetch header rules and URL parser, for the `Headers`, `Response`, and `Request` classes; `urlPatterns` its URL pattern compiler, for the `URLPattern` class; `forms` and `mimeTypes` its form encodings and MIME type parser, for `URLSearchParams` and form and blob bodies; `encodings` its text encodings, for `TextDecoder` and `TextEncoder`; `base64` its forgiving-base64, for `atob()` and `btoa()`; `styleDeclarations` its style declaration parser, for `element.style` and `CSS.supports()`; `baseURLs` its document base URLs, which the engine resolves URLs against, so `<base href>` counts.
  Both `run`s also take `windowGeometry:`, the page's `WindowGeometryReading`, so its scripts see the viewport the caller styles it at (#3607); without one the window has no viewport.
  And `policies:`, the page's `DocumentPolicies` (#3904): its Content Security Policies, which the caller backs with WebSecurity's `CSPList`.
  Each document of the run has one of its own (`PageFrames.connect`): a frame's or popup's is the one its response's headers deliver (`delivered(by:)`), or for a srcdoc document or a `blob:`, `data:`, or `about:` URL, a clone of its parent's as the navigation started (`inherited(from:in:)`); the initial about:blank document shares its creator's.
  `setServices(of:)` gives the document's host the checks the engine asks: Trusted Types, nonce hiding, event handler content attributes, inline styles, `WebSocket` connections, and the base URL.
  `sandboxesOrigin` gives the document a new opaque origin; the other flags of a `sandbox` directive do nothing.
  `allowsFraming(at:origin:ancestorOrigins:)` says whether a frame's response may be framed there (#3905); one that may not loads an empty document with an opaque origin, and the iframe's `load` still fires.
  `scriptPolicy`, a `ScriptPolicyChecking` (#3660), checks each `script` element of the document, the parser's and those a script inserts, before it runs, an inline one by its text and an external one by its request (a `ScriptRequest`, the parser's with no client, since the host does not hold the tree while it is parsed), before it is read or fetched.
  A blocked script does not run, and a blocked external one fires `error`, through the engine's `ScriptElementEvents` for the parser's (#3678); a `ScriptPolicyCheck`'s violations are reported at the document.
  Each check is handed the element's cryptographic nonce (#3739): the engine's slot (`DocumentHost.cryptographicNonces`), which nonce hiding leaves it in, or the `nonce` attribute when no change reached the slot.
  Without one, every script runs.
  The caller backs `baseURLs` with `HTMLElements`' `DOMTree.baseURL(of:)`: this package cannot depend on `HTMLElements`, which depends on `TextEncoding`, whose tests depend on this package.
- `run(engine:selectors:computedStyle:headerRules:urls:urlPatterns:forms:mimeTypes:encodings:base64:cookieStore:documentCookies:styleDeclarations:images:baseURLs:referrerPolicy:fetcher:) async`: the same, with the page's `fetch()` going to the caller's `ResourceFetching` (Fetch's tests back it with Fetch against wptserve).
  `images`, when given, is the page's `ImageDecoding`, which decodes what its `img` elements fetch (#2465).
  `referrerPolicy` is the policy the page's response's `Referrer-Policy` header gives it, which its srcdoc documents inherit; the empty string by default.
  `fetchesDocument:` has the page's own document come from the fetcher too, requested as a navigation with no client (#4048), for a page that tests its own response; it counts towards the documents a run loads.
  It is not the default: a `.sub.` page from wptserve names the ports that server really has, which the page's URL does not.
  A streamed fetch's answer and each answer to a read of its body wait to run as tasks of the page's run too; once the page cancels the fetch or its body, the run no longer waits on them, so an aborted body that never ends does not hold the page.
  With `policies:`, each document's `requestPolicy`, a `RequestPolicyChecking` (#3883), checks each request its window makes (`fetch()`, `XMLHttpRequest`, images, media, style sheets) before it reaches the fetcher (`PolicedFetches`), and a blocked one is a network error.
  So is the navigation of an iframe of the document, which then loads an empty document; the requests an initial about:blank document makes are not checked.
  A blocked request is answered a millisecond later on the page's clock (`BlockedFetch`), and one run loads at most `PageFrames.maximumLoads` frame documents, so a page that navigates a frame again at each load times out instead of running out of memory.
  It also takes `cookieStore:`, the caller's `PageCookieStoreAccess` for the window's `cookieStore`; as with fetches, each answer waits to run as a task of the page's run, and so does each change it reports (`observeChanges(_:)`).
  Before each task the run has the caller report every change made so far (`reportChanges()`), so a change `document.cookie` made, which no answer waits on, comes before a later timer fires.
  And `documentCookies:`, the caller's `DocumentCookieAccess` for `document.cookie`, which answers at once, as the attribute is synchronous; without one, `document.cookie` reads "" and ignores writes.
  And `webSockets:` (#4230), the caller's `WebSocketConnecting` for the page's `WebSocket` objects, whose connections the run watches (`WatchedWebSockets`).
  The clock does not move while a connection opens or closes; once every connection is open and nothing has come or been sent for three seconds of real time, it does, and a page's connections hold it for a minute in all.
  `policies` that set the host's `webSockets` replace the caller's, and the run does not watch those: they must answer before `connect` returns.
  Only the page's own window has it: a frame's or popup's has no connections yet (#4231).
  The caller closes the connections the page leaves open.
  And `testDriver:`, the caller's `TestDriving`, which answers `test_driver.get_all_cookies()`, `get_named_cookie()` (the first of all the cookies with that name), and `delete_all_cookies()` for the page's URL, with `TestDriverCookie`s as WebDriver serializes them; without one, the commands reject as upstream's do.
- `TestharnessPage.servedHeaders` (#3684): the headers wptserve would send with the page, as `HeaderEntry`s: its directory's `__dir__.headers`, then its own `.headers`, each read from `.sub.headers` with `ServerSubstitutions` applied when there is one, as wptserve's `load_headers` does.
  A caller that applies a header itself (a Content Security Policy) reads them here rather than the file.
- `CheckoutFetcher(page:)`: a `ResourceFetching` for a page run without wptserve (#3215), which answers each request with what the server would serve from the page's checkout, its substitutions and the headers of the files beside it included, and a 404 for anything else, so a page that fetches its test data (the `sanitizer-api` `.sub.dat` files) runs through the async `run`.
- `TestharnessResults.caseResults`: ConformanceRunner `CaseResult`s for `Ratchet.check(_:)`, one per subtest by name, plus `TestharnessResults.harnessCaseID` when the harness errored, timed out, never completed, or a script threw.

The caller supplies the engine (`JavaScriptCoreEngine` today) and the page's `SelectorParsing` and `ComputedStyleReading`, built on `Selectors` and `Style`; this package depends on neither.

Consumed: ConformanceRunner, `DOM`, `DocumentParser`, `PageScripts`, and `ScriptEngineInterface`.

## Conformance

None of its own: it is how other packages run theirs.
Its tests run the pages in `Tests/Fixtures/wpt/` with JavaScriptCore and the `testharness.js` that `script/bootstrap` fetches at the commit the other packages use.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

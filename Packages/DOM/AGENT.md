# DOM

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The node tree of the [DOM Standard](https://dom.spec.whatwg.org/): documents, doctypes, document fragments, elements, text, comments, processing instructions, CDATA sections, and attributes; the tree mutation algorithms with their validity checks; traversal and lookup; namespaces and name validation.

Also here: boundary points, static ranges, and the Selection API's model of a selection, as values (see "Ranges and selections are values").

Not here: events, live ranges, mutation observers, shadow trees, custom elements, anything HTML-specific except the `template` element's template contents, which change what the tree algorithms do (the rest is the Document package), and anything about JavaScript bindings (that is the Bindings package).
Parsing is the HTMLParser package's job; it emits tree-construction events and something else applies them to this tree.

## Contract

Exposed to other packages:

- `DOMTree`: a value that owns every node of a group of documents that can exchange nodes.
  All reading and mutation goes through it.
- `NodeID`: a small `Sendable`, `Hashable` handle naming one node of a `DOMTree`.
  It says nothing about how nodes are stored.
- `DocumentOrigin` and `OpaqueOriginID`: a document's origin, compared with `==` for same origin.
  On the tree, the origin's domain, `domain(of:)` and `setDomain(_:of:)`, and `isSameOriginDomain(_:as:in:)` for "same origin-domain".
- `NodeKind`, `DocumentLanguage`, `DocumentMode`, `DocumentPosition`, `Attribute`, `DOMError`, `DOMChange`: plain values.
- `AttributeNodeID`: a handle naming one `Attr` node, which is not a node of the tree (see "Attr nodes are a side table").
- Ranges and selection, plain values: `BoundaryPoint`, `BoundaryPointPosition`, `StaticRange`, `TextPart`, `Selection`, `SelectionDirection`; on the tree, `index(of:)`, `length(of:)`, `position(of:relativeTo:)`, `precedes(_:_:)`, `isValid(_: StaticRange)`, `isContained(_:in:)`, `textParts(in:)`, and `string(of:)`.
  A range's contents algorithms (#3288), for the bindings' `Range`: `cloneContents(of:)`, and `extractContents(of:)`, `deleteContents(of:)`, `insert(_:into:)`, and `surroundContents(of:with:)`, which take the range `inout` and set it as the standard sets a live range at their end (see "Ranges and selections are values").

Consumed from other packages: Infra's code point classes, ASCII case, splitting on ASCII whitespace, and namespaces (`.htmlNamespace` and the rest), which callers import from Infra too.

What each consumer is expected to use:

- A tree builder: `createDocument`, the non-throwing `createElement(localName:namespace:prefix:in:)`, `setAttribute(_: Attribute, on:)`, `createTextNode`, `createComment`, `createProcessingInstruction(uncheckedTarget:data:in:)`, `createDocumentType(name:...)`, `append`, `insert`, `setMode`, and `templateContents(of:)`, the fragment a `template`'s children go into.
  `append` and `insert` throw when the standard says the node cannot go there (a second element in a document, say); the parser's rule for that case is to drop the node.
- A document loader: `setURL(_:of:)` and `setEncodingName(_:of:)` with the response's URL serialized and the encoding's name.
  Whoever needs either back (bindings for `document.URL` and `characterSet`, base URL resolution) reads `url(of:)` and `encodingName(of:)`, which accept any node and answer for its node document.
  Navigation sets the origin with `setOrigin(_:of:)`: `.tuple` with WebURL's serialization of a tuple origin, `.opaque(OpaqueOriginID())` for an opaque one, or `inheritOrigin(from:into:)` for a document that inherits its creator's origin (an `about:blank` or `srcdoc` document), which shares the creator's origin, domain included, from then on.
  `setOrigin` always makes a new origin with a null domain, even from a copy of another document's `origin(of:)`.
  The `document.domain` setter checks what the standard asks and calls `setDomain(_:of:)`; WindowProxy and Location checks ask `isSameOriginDomain`.
  Creating an `iframe` `srcdoc` document or an `about:blank` document, it sets the container's or creator's base URL, serialized, with `setAboutBaseURL(_:of:)`; HTMLElements reads `aboutBaseURL(of:)` for the fallback base URL.
- Selector matching and style: `following(_:within:)`, `parent(of:)`, the sibling reads, `kind(of:)`, `localName(of:)`, `namespaceURI(of:)`, `id(of:)`, `hasClass(_:of:ignoringASCIICase:)`, `attribute(localName:namespace:of:)`.
  These allocate nothing.
- Layout: `firstChild(of:)`, `nextSibling(of:)`, `parent(of:)`, `kind(of:)`, `data(of:)`.
- Whoever owns the tree and must react to its changes (style and layout invalidation, a document layer running `<script>` and `<style>`): `startRecordingChanges()`, then `takeChanges()` whenever it wants the `DOMChange`s since the last call.
- Whoever keeps something computed from the tree without owning it (a script engine's live collections): `mutationCount`, which every mutation raises, recording on or off; the answer is stale once it moved.
  A reader given one tree after another (a page's and its frames') also compares `identity`, since two trees can have equal counts and node IDs; a copy of a tree shares it.
  There is one log per tree, so one owner drains it and hands the records to the others.
- Bindings: everything; each method names the member of the standard it implements.
  Freeing nodes goes through `reclaim(keeping:)` and `isValid(_:)`, under the protocol in "How the JavaScript engine holds nodes".

How the API is shaped, so additions stay consistent:

- Everything is a method on `DOMTree` that takes the `NodeID` it is about: `tree.kind(of: node)`, `tree.setAttribute("id", "main", on: element)`.
- Operations that the standard exposes to scripts keep the standard's checks and throw `DOMError`, whose cases are the standard's `DOMException` names.
- Where a parser needs to do what scripts may not (an element or attribute name the checks would refuse), there is a second, non-throwing method that takes the names as given: `createElement(localName:namespace:prefix:in:)`, `setAttribute(_: Attribute, on:)`, `createDocumentType(name:...)`.
- A read that only makes sense for one kind of node returns nil (or an empty list) for the others instead of trapping.
- Each method's documentation links the section of the standard it implements.

Two things every consumer must know, because `DOMTree` is a value:

- Keep the tree in one stored property and mutate it there.
  A computed property that gets the tree, changes it, and sets it back copies every node on every change.
  Pass it to functions as `inout`.
- Do not create or change nodes inside the arguments of a read.
  In `tree.textContent(of: tree.createTextNode("x", in: document))` Swift takes its copy of `tree` for the read before the argument adds the node, so the read does not know the node and traps.
  Create first, on its own line, then read.

The storage behind `DOMTree` (see Decisions) is private.
Do not expose row numbers, arrays, or anything else that would let a consumer depend on it.

## Conformance

"Done" is defined by web-platform-tests, folder `dom/nodes`, plus the DOM side of `html/semantics/scripting-1/the-template-element`.
Those tests are JavaScript and nothing in this repo can run them yet, so there is no ratchet to keep for this package yet.
Until there is one:

- `script/bootstrap` fetches `dom/` and `html/semantics/scripting-1/the-template-element/` at a pinned commit to `Suites/wpt` for reading.
- Cases are ported by hand into Swift tests.
  Each ported test carries a comment naming the wpt commit and the file it came from.
- When the Bindings package can run wpt against this tree, the ratchet (expected failures per upstream file) belongs there or here; decide then.

## Benchmark

`script/benchmark` builds and runs the `DOMBenchmark` executable in release mode.
It is not part of `script/test`.
Pass a node count to change the tree size: `script/benchmark 50000`.
Add `public` to measure only `DOMTree` itself (`script/benchmark 1000000 public`), which is quicker when comparing two versions of it.
The machine is often shared with other builds, so compare versions by interleaving runs of both binaries, not against a number recorded on another day.

It compares storage designs on a page-shaped tree: building it by appending in document order, matching by name and by class in tree order, walking from every node to the root, moving children, and tearing the tree down.
Re-run it before changing the storage design, and add a candidate there before adopting it.

Its last row is not a candidate but `DOMTree` itself, driven through its public API from another module, as consumers do.
Watch that row when changing anything on a hot path.

## Not here yet

In rough order of who is waiting for it:

- The standard's mutation records, built on the change log (see "A change log the owner drains").
- Freeing `Attr` nodes in `reclaim` (see "Attr nodes are a side table").
- Shadow trees, events, live ranges (`Range`, updated by the mutation algorithms), live collections, `NodeIterator` and `TreeWalker`.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

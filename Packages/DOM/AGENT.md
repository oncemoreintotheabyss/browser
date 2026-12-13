# DOM

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The node tree of the [DOM Standard](https://dom.spec.whatwg.org/): documents, doctypes, document fragments, elements, text, comments, processing instructions, CDATA sections, and attributes; the tree mutation algorithms with their validity checks; traversal and lookup; namespaces and name validation.

Also here: boundary points, static ranges, and the Selection API's model of a selection, as values (see "Ranges and selections are values").

Not here: events, live ranges, mutation observers, shadow trees, custom elements, anything HTML-specific except the `template` element's template contents, which change what the tree algorithms do (the rest is the Document package), and anything about JavaScript bindings (that is the Bindings package). Parsing is the HTMLParser package's job; it emits tree-construction events and something else applies them to this tree.

## Contract

Exposed to other packages:

- `DOMTree`: a value that owns every node of a group of documents that can exchange nodes. All reading and mutation goes through it.
- `NodeID`: a small `Sendable`, `Hashable` handle naming one node of a `DOMTree`. It says nothing about how nodes are stored.
- `DocumentOrigin` and `OpaqueOriginID`: a document's origin, compared with `==` for same origin. On the tree, the origin's domain, `domain(of:)` and `setDomain(_:of:)`, and `isSameOriginDomain(_:as:in:)` for "same origin-domain".
- `NodeKind`, `DocumentLanguage`, `DocumentMode`, `DocumentPosition`, `Attribute`, `Namespace`, `DOMError`, `DOMChange`: plain values.
- `AttributeNodeID`: a handle naming one `Attr` node, which is not a node of the tree (see "Attr nodes are a side table").
- Ranges and selection, plain values: `BoundaryPoint`, `BoundaryPointPosition`, `StaticRange`, `TextPart`, `Selection`, `SelectionDirection`; on the tree, `index(of:)`, `length(of:)`, `position(of:relativeTo:)`, `precedes(_:_:)`, `isValid(_: StaticRange)`, `isContained(_:in:)`, `textParts(in:)`, and `string(of:)`.

Consumed from other packages: nothing.

What each consumer is expected to use:

- A tree builder: `createDocument`, the non-throwing `createElement(localName:namespace:prefix:in:)`, `setAttribute(_: Attribute, on:)`, `createTextNode`, `createComment`, `createProcessingInstruction(uncheckedTarget:data:in:)`, `createDocumentType(name:...)`, `append`, `insert`, `setMode`, and `templateContents(of:)`, the fragment a `template`'s children go into. `append` and `insert` throw when the standard says the node cannot go there (a second element in a document, say); the parser's rule for that case is to drop the node.
- A document loader: `setURL(_:of:)` and `setEncodingName(_:of:)` with the response's URL serialized and the encoding's name. Whoever needs either back (bindings for `document.URL` and `characterSet`, base URL resolution) reads `url(of:)` and `encodingName(of:)`, which accept any node and answer for its node document. Navigation sets the origin with `setOrigin(_:of:)`: `.tuple` with WebURL's serialization of a tuple origin, `.opaque(OpaqueOriginID())` for an opaque one, or `inheritOrigin(from:into:)` for a document that inherits its creator's origin (an `about:blank` or `srcdoc` document), which shares the creator's origin, domain included, from then on. `setOrigin` always makes a new origin with a null domain, even from a copy of another document's `origin(of:)`. The `document.domain` setter checks what the standard asks and calls `setDomain(_:of:)`; WindowProxy and Location checks ask `isSameOriginDomain`. Creating an `iframe` `srcdoc` document or an `about:blank` document, it sets the container's or creator's base URL, serialized, with `setAboutBaseURL(_:of:)`; HTMLElements reads `aboutBaseURL(of:)` for the fallback base URL.
- Selector matching and style: `following(_:within:)`, `parent(of:)`, the sibling reads, `kind(of:)`, `localName(of:)`, `namespaceURI(of:)`, `id(of:)`, `hasClass(_:of:ignoringASCIICase:)`, `attribute(localName:namespace:of:)`. These allocate nothing.
- Layout: `firstChild(of:)`, `nextSibling(of:)`, `parent(of:)`, `kind(of:)`, `data(of:)`.
- Whoever owns the tree and must react to its changes (style and layout invalidation, a document layer running `<script>` and `<style>`): `startRecordingChanges()`, then `takeChanges()` whenever it wants the `DOMChange`s since the last call. There is one log per tree, so one owner drains it and hands the records to the others.
- Bindings: everything; each method names the member of the standard it implements. Freeing nodes goes through `reclaim(keeping:)` and `isValid(_:)`, under the protocol in "How the JavaScript engine holds nodes".

How the API is shaped, so additions stay consistent:

- Everything is a method on `DOMTree` that takes the `NodeID` it is about: `tree.kind(of: node)`, `tree.setAttribute("id", "main", on: element)`.
- Operations that the standard exposes to scripts keep the standard's checks and throw `DOMError`, whose cases are the standard's `DOMException` names.
- Where a parser needs to do what scripts may not (an element or attribute name the checks would refuse), there is a second, non-throwing method that takes the names as given: `createElement(localName:namespace:prefix:in:)`, `setAttribute(_: Attribute, on:)`, `createDocumentType(name:...)`.
- A read that only makes sense for one kind of node returns nil (or an empty list) for the others instead of trapping.
- Each method's documentation links the section of the standard it implements.

Two things every consumer must know, because `DOMTree` is a value:

- Keep the tree in one stored property and mutate it there. A computed property that gets the tree, changes it, and sets it back copies every node on every change. Pass it to functions as `inout`.
- Do not create or change nodes inside the arguments of a read. In `tree.textContent(of: tree.createTextNode("x", in: document))` Swift takes its copy of `tree` for the read before the argument adds the node, so the read does not know the node and traps. Create first, on its own line, then read.

The storage behind `DOMTree` (see Decisions) is private. Do not expose row numbers, arrays, or anything else that would let a consumer depend on it.

## Conformance

"Done" is defined by web-platform-tests, folder `dom/nodes`, plus the DOM side of `html/semantics/scripting-1/the-template-element`. Those tests are JavaScript and nothing in this repo can run them yet, so there is no ratchet to keep for this package yet. Until there is one:

- `script/bootstrap` fetches `dom/` and `html/semantics/scripting-1/the-template-element/` at a pinned commit to `Suites/wpt` for reading.
- Cases are ported by hand into Swift tests. Each ported test carries a comment naming the wpt commit and the file it came from.
- When the Bindings package can run wpt against this tree, the ratchet (expected failures per upstream file) belongs there or here; decide then.

## Benchmark

`script/benchmark` builds and runs the `DOMBenchmark` executable in release mode. It is not part of `script/test`. Pass a node count to change the tree size: `script/benchmark 50000`. Add `public` to measure only `DOMTree` itself (`script/benchmark 1000000 public`), which is quicker when comparing two versions of it. The machine is often shared with other builds, so compare versions by interleaving runs of both binaries, not against a number recorded on another day.

It compares storage designs on a page-shaped tree: building it by appending in document order, matching by name and by class in tree order, walking from every node to the root, moving children, and tearing the tree down. Re-run it before changing the storage design, and add a candidate there before adopting it.

Its last row is not a candidate but `DOMTree` itself, driven through its public API from another module, as consumers do. Watch that row when changing anything on a hot path.

## Not here yet

In rough order of who is waiting for it:

- The standard's mutation records, built on the change log (see "A change log the owner drains").
- Freeing `Attr` nodes in `reclaim` (see "Attr nodes are a side table").
- Shadow trees, events, live ranges (`Range`, updated by the mutation algorithms), live collections, `NodeIterator` and `TreeWalker`.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### A document's origin is a `DocumentOrigin`

A tuple origin is kept as its serialization, which WebURL makes canonical, so `==` is same origin; an opaque origin is an `OpaqueOriginID`, because two opaque origins both serialize as `null` and still differ. The origin lives in the document's record, so it travels with the tree's snapshots. Rejected: a plain string (loses opaque identity); a token in DOM with a table from token to WebURL's `Origin` kept by the host (outside the value-type tree, it falls out of step with snapshots); depending on WebURL (breaks the leaf).

`OpaqueOriginID()` mints from one process-wide atomic counter, not a counter the browsing-context owner keeps: a new document's origin is a new opaque origin, so DOM must mint too, and two counters would hand out the same IDs. With several processes it must become globally unique (a UUID, say), which changes nothing outside this type.

The origin's domain is not part of `DocumentOrigin` (issue 1074), so `==` stays same origin and every `switch` over the enum still compiles. Rejected: a domain in `.tuple`, which would make two same-origin documents unequal once one sets `document.domain`. The standard's origin is one shared object, so a later `document.domain` reaches every document holding it: a creator and the `about:blank` or `srcdoc` document that inherits its origin, and a document and its clone. Each document's record holds an `OriginIdentity` (minted like `OpaqueOriginID`), which `inheritOrigin` and cloning copy and `setOrigin` replaces, and the tree keeps the domain per identity (issue 1194). Rejected: a reference type holding the domain, which would break a snapshot of the tree; copying the domain into every sharer on each set, which needs the same identity to find them. Limit: the sharing is within one `DOMTree`, which holds every document that can exchange nodes; documents in two trees each keep their own domain. The setter's checks (sandboxing, the `document-domain` policy, the registrable domain suffix) need the URL parser and live above DOM.

### A document's URL and encoding are strings

DOM stores the URL serialized and the encoding's name, and never parses either, so it stays a leaf. Code that needs a URL's parts parses the string with WebURL (HTMLElements, for hyperlinks and the base URL). Rejected: depending on WebURL to hold a URL record, which breaks the leaf; a URL type supplied by the host, whose generic parameter would leak through all of `DOMTree`. The reads take any node and answer for its node document, which is what base URL resolution asks; the setters, like `setMode`, change only a document.

### Ranges and selections are values

Text selection in the Swift engine needs places in the DOM and the text between them, so this package has boundary points, their order (the standard's "position of a boundary point", step for step), `StaticRange` with its validity check, "contained", and the `Range` stringifier as `string(of:)` and `textParts(in:)` (which text nodes, which code units). A `Selection` is the Selection API's anchor and focus, with its range and direction worked out against a tree. All are plain values, like `NodeID`: they do not follow changes to the tree. Rejected for now: live `Range` objects, which the insert, remove, split, and normalize algorithms must update (the standard's "live range" steps in each); nothing changes a page's tree yet while a selection is shown, and the selection's owner can drop it on any recorded change. When scripts run, live ranges go in the tree as a side table the mutation algorithms walk, and `Selection` holds one. Range tests are written from the standard's algorithms: web-platform-tests' `dom/ranges` need a script engine.

### Selectors reach the tree through a protocol

Chosen: `matches(_:selector:)` and `closest(_:matching:)` take any `ElementSelector`, a one-method protocol this package defines: given an element, the scoping root, and the tree, say whether it matches. The tree decides which elements are tried (the element, then each ancestor that is an element) and keeps the original element as the scoping root throughout; the selector does the rest. Both are generic, not existential, so the selector's matching is specialized.

How the bindings will connect it: the Bindings package depends on DOM and Selectors. For `el.matches(text)` it parses `text` with `SelectorParser.parseSelectorList(_:)`, throws `DOMError.syntax` when that returns nil, and passes a small struct holding the `SelectorList` that conforms to `ElementSelector` by wrapping the tree in a `SelectorTree` conformance (the one in Selectors' tests, `DOMSelectorTree`, to copy) and asking a `SelectorMatcher` with `scope` set to the scoping root. `querySelector` will go the same way.

Rejected: DOM depending on Selectors (Selectors' tests already depend on DOM, and the plan keeps DOM a leaf), and taking a closure (a protocol names the scoping root and documents the contract). Added `DOMError.syntax` for the bindings and for `insertAdjacentElement`'s position.

### Character data offsets count UTF-16 code units

Chosen: `substringData`, `insertData`, `deleteData`, `replaceData`, `splitText`, and `dataLength(of:)` count in UTF-16 code units, as scripts do, and take `Int`s: an offset that is negative or past the end throws `indexSize`, and a count that is negative or runs past the end stops at the end. Converting a JavaScript number to `unsigned long` (wrapping modulo 2^32) is the bindings' job. Each operation builds the new data as UTF-16 and stores it as a `String` through `setData`, so it is recorded like any other change to character data.

Cost: data is stored as a `String`, which cannot hold a lone surrogate, so an offset that splits a surrogate pair leaves U+FFFD where the half was. `CharacterData-surrogates.html` fails for that reason and is not ported. Storing data as UTF-16 arrays would fix it at the price of converting at every read by style, layout, and serialization; not worth it until a page needs it.

`splitText` makes a `Text` node even when splitting a CDATA section, as the standard says.

### Attr nodes are a side table

Chosen: an `Attr` node is an `AttributeNodeID`, an index into a side array of records (owner element or nil, node document, the attribute). Elements keep storing plain `Attribute` values in the slots; a record is made only when a script asks for an attribute as a node (`attributeNode(_:of:)`, `attributeNode(at:of:)`, `createAttribute`), and a dictionary from element to its attached `Attr` nodes makes the next ask return the same one. While attached, a record's value and prefix are read from the element's slot, so `setAttribute`, `getAttribute`, the parser, and matching never look at the side table. Removing an attribute by any path, and freeing an element in `reclaim(keeping:)`, detaches its `Attr` node, copying the value into the record. The common paths pay one test of an empty dictionary on removal.

Rejected: a `.attribute` case of `NodeKind` with a row per `Attr`. Adding a case to a public enum breaks every exhaustive `switch` over it in Style and Selectors, and an `Attr` is never in a tree, so every tree read would have to expect one. Rejected: making the `Attr` identity (element, namespace, local name) in the bindings, as the older decision below suggested: `setAttributeNode` moves one `Attr` between elements and a removed `Attr` keeps its value, which needs state here.

Added `DOMError.inUseAttribute`. No package outside DOM switches over `DOMError`.

Not yet: `Attr` records are never freed, and `reclaim(keeping:)` does not take them. The bindings must pass, for every `Attr` a script holds, its owner element or (when detached) its node document, so the `NodeID`s in the record stay valid. A future `reclaim` overload can take the `AttributeNodeID`s to keep.

### Attributes in one array for the whole tree

Chosen: every attribute of every element is an `Attribute` in one array the tree owns, `attributeSlots`; an element's record holds where its attributes start and how many there are (two `UInt32`s where the list used to be, so the record is no bigger). An element's attributes are contiguous and in order. Adding one to an element whose range is not at the end of the array first moves the range to the end and empties the old slots; removing one moves the rest of the range up. When more than half the array (and more than 1,024 slots) is unused, it is compacted in one pass over the element records, only between operations, never while a range is moving. Freeing an element empties its slots. Copies append the original's attributes one by one (by index: a slice of the array held across an append would copy the whole array, which is also why moving a range appends slot by slot).

Why: each element with attributes used to make one heap allocation for its list, which building and tearing down paid for. A parser adds an element's attributes right after creating it, so its range is at the end of the array and nothing ever moves while a page is built.

Measured first as two candidates in `script/benchmark` (`script/benchmark 1000000 attributes`): a row arena with string names and either a list per element or one array, otherwise identical. Quiet runs, nanoseconds per node: build 47.3 to 50.0 against 43.6 to 46.8, teardown 22.7 to 23.3 against 8.6 to 8.9, the reads the same. Then `DOMTree` itself, interleaved runs of `script/benchmark 1000000 public` before and after:

| `DOMTree` through its public API | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|----------------------------------|------:|-----------:|------------:|-------------:|-------:|---------:|
| a list per element               |  84.8 |       14.7 |        33.1 |         16.2 |   17.0 |     22.7 |
| one array for the tree           |  72.0 |       14.9 |        33.5 |         15.4 |   17.2 |      8.8 |

Cost: `attributes(of:)` now copies the element's attributes into a new array instead of handing out the stored one; it is used for serialization, not on the matching paths, which read the slots in place. Changing an attribute of an element whose range is not at the end moves its attributes, which a script setting attributes on old elements pays for; the compaction bounds the waste at half the array.

Rejected: a list per element (the old design, slower above); a fixed number of inline attributes per record (it grows every element, most of which have one or two attributes, and still needs a fallback).

### An index of IDs for the whole tree, filtered at lookup

Chosen: one dictionary for the whole `DOMTree` from ID to the rows of every element that has that ID, wherever the element is (any document, template contents, a detached subtree). Only attribute changes and copies update it; insertion, removal, and adoption never touch it. `element(withID:in:)` takes the candidates that are descendants of the root (a walk up from each candidate) and returns the first in tree order. Tree order, not the order IDs were set, still decides between duplicates.

Rejected: an index per document of connected elements only, as engines keep for `getElementById`. Keeping it right means walking every inserted or removed subtree for IDs on every insertion and removal, which the parser does all day, and adoption would have to move entries between documents. The cost moved here is a lookup that grows with the number of elements sharing one ID across the tree, which is one in a valid page.

Cost: a set of an attribute checks whether its local name is two bytes long before comparing it with `id`. Building the benchmark's tree measured 76 to 77 nanoseconds per node against 75 to 77 without the index (interleaved runs, `script/benchmark 1000000 public`; the workload has no IDs).

### A change log the owner drains

Chosen: every mutation appends a `DOMChange` to a list in the tree while recording is on, and the owner takes the list with `takeChanges()` whenever it wants. Records are plain data: insertion with the parent and the new siblings, removal with the old parent and old siblings, an attribute set (old value nil when added) or removed with its local name, namespace, and old value, and a character data change with the old value. There is one record per node: moving a node is a removal then an insertion, and inserting a fragment moves each child. Recording happens in the few primitives every mutation goes through (`link`, `unlink`, the three attribute list changes, the character data change), so no public method can forget it. Copies made by `clone` record their own assembly, which nobody can be watching; that is harmless and keeps the primitives simple.

Recording is off until `startRecordingChanges()`, and then each mutation tests one flag. Measured on the benchmark's build (interleaved runs, `script/benchmark 1000000 public [recording]`, nanoseconds per node): off 75.1 to 75.3 against 74.7 to 74.9 before the log existed, so within noise; on 96.5 to 97.2, because every node then appends a record and every element an attribute record holding its strings.

Rejected: callbacks (they would make `DOMTree` hold closures, losing `Sendable` and value semantics); a ring buffer that always records (it costs on every mutation whether anyone reads it or not, and a full ring loses records, so a consumer would need a way to know it missed some); a log per consumer (the owner fans out instead, which keeps the tree's state small).

What the standard's mutation records will need from this (DOM, "Mutation observers"):

- A `childList` record lists all nodes added and removed by one operation, with the previous and next sibling of the whole batch. Per-node records do not say where an operation starts and ends; the bindings will need either an operation marker in the log or to build records inside the method that performs the operation.
- Inserting a fragment queues one record for the fragment's removed children (with the suppress observers flag, so only when observed) and one for the insertion; replacing all children queues one record. Here those are sequences of per-node records.
- An attribute record names the attribute's local name and namespace and carries the old value only when an observer asked for it; this log always carries it.
- `characterData` records carry the old value, as here. Observers on ancestors with `subtree` are matched by walking up from the target at the time of the mutation, which the log cannot do later; that is another reason the bindings may build records at the call rather than from the drained log.
- Transient registered observers on removed nodes, and the "suppress observers" flag the parser and `replaceAll` use, have no equivalent here yet.

### The parser's processing instruction entry point is labeled `uncheckedTarget:`

`createProcessingInstruction(target:data:in:)` already names the throwing, script-facing method, and the existing signatures cannot change. The non-throwing one is `createProcessingInstruction(uncheckedTarget:data:in:)`. Rejected: an unlabeled first argument, which reads as the same method.

### `adopt(_:into:)` takes any node as the document

It adopts into the given node's node document, as the creation methods treat `in:`. Before, a non-document left nodes whose node document was not a document, which the template adopting steps would index out of range on. Recorded as a bug fix.

### Template contents live in the DOM

Chosen: every element created in the HTML namespace with local name `template`, by any path (`createElement` in all its forms, `clone`, `importNode`, the parser), gets its template contents at creation: a document fragment whose host is the template and whose node document is the template's node document's appropriate template contents owner document (HTML, "The `template` element"). The tree algorithms run the template's steps: adoption adopts the contents into the new document's owner document, cloning with `subtree` copies the contents' children, and the pre-insert and replace checks use "host-including inclusive ancestor", so a template cannot go into its own contents. `templateContents(of:)` and `host(of:)` read them.

- Storage: two dictionaries keyed by row (template to contents, contents to host), like processing instruction targets: templates are rare, so they do not earn a column. A template's row also carries a flag, `hasTemplateContents`, which fits in the row's padding (the row is still 32 bytes), so adoption, cloning, and the hierarchy check test a bit instead of hashing. The inert document is recorded on the document's record.
- Cost: element creation checks for a template by counting the local name's UTF-8 bytes before comparing it with `template`. Comparing the strings first, or copying the record out to compare, added 5 to 25 nanoseconds to every element built; with the count first, building measured 71 to 77 nanoseconds per node against 70 to 77 before (interleaved runs on a loaded machine, `script/benchmark 1000000 public`).
- The inert template document is made the first time a document needs one, for every document. The standard makes one per document "not created by this algorithm", whether or not it has a browsing context; the test that template contents' owner differs from the template's document holds for documents without one too. It has the same language as its document, and the default content type for that language (`text/html` for HTML).
- A copy of a document does not share its inert template document; it gets its own when it needs one.
- Cloning and adoption reach nested template contents through a work list, not recursion, for the same reason the tree walks do not recurse.
- "Host-including inclusive ancestor" only walks up through hosts when the node being inserted has children or template contents; a fresh leaf, which is what a parser inserts, costs what it did.

Rejected: leaving template contents to the Document package or to `DocumentParser`'s side table. Their existence changes adoption, cloning, and the hierarchy checks, which are this package's algorithms, and a side table outside would not be told when `clone` or `adopt` runs.

### Creation methods accept any node as the document

Every creation method takes `in:`, the document the node is created for. Passing a node that is not a document used to produce a node whose node document was not a document. Now any node stands for its node document. Rejected: trapping, and making `in:` a distinct `DocumentID` type, for the same reasons as "Kind-specific reads return nil for other kinds".

### The reads that traversal is made of are inlinable

Chosen: `kind(of:)`, `nodeDocument(of:)`, the parent, child, and sibling reads, `hasChildren`, `following`, `followingSkippingDescendants`, `root(of:)`, and `contains` are `@inlinable`, and the row type they read is `@usableFromInline`. Element name reads take one field out of the element's record in place instead of copying the record. `hasClass` answers a class selector without building the class list.

Why: the prototype arenas in the benchmark live in the benchmark's own module, so the compiler inlines everything. The real `DOMTree` is called from other modules, and measured through its public API it was 2 to 9 times slower than the prototype until this change. Same machine and workload as the storage decision below, nanoseconds per node:

| `DOMTree` through its public API | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|----------------------------------|------:|-----------:|------------:|-------------:|-------:|---------:|
| before                           |  71.2 |       33.1 |        92.8 |         45.2 |   36.4 |     22.1 |
| after                            |  70.3 |       12.8 |        29.4 |         15.1 |   14.8 |     21.6 |
| row arena prototype              |  15.4 |        7.5 |        10.2 |         18.9 |    8.2 |      0.7 |

What is left: matching compares strings where the prototype compares integers, and classes are parsed from the attribute on every read. Build and teardown are dominated by one heap allocation per element that has attributes (its attribute list), plus the standard's validity checks on every append. If building needs to be faster, the next step is to keep all attributes in one array owned by the tree, with each element holding a range into it; add that to the benchmark first.

Cost: the layout of a row is now visible to the compiler when it builds other packages, so changing it means rebuilding them. It is still not something their source can name.

### Cloning walks with a loop, not recursion

`clone(_:subtree:)` copies a subtree iteratively. The standard describes it recursively, but scripts can nest elements far deeper than the stack is (the test clones a chain 200,000 deep). The same goes for every other walk in this package: none recurses per level of the tree.

### `replaceChildren` takes one node, not a list

The standard's `replaceChildren(...nodes)` first converts its arguments (nodes and strings) into a single node, wrapping several in a document fragment. That conversion was first left to the bindings, so `replaceChildren(of:with:)` takes the already-converted node or nil. It now also lives here (`NodeOrString`, and the list forms of `prepend`, `append`, `replaceChildren`, `insert(_:before:)`, `insert(_:after:)`, and `replace(_:with:)`), because `before`, `after`, and `replaceWith` pick their reference sibling before converting, which the bindings cannot do in one call. An empty list converts to nil rather than an empty fragment; inserting an empty fragment changes nothing, so the two behave the same. Its validity check excludes all of the parent's current children, as the standard now says, so replacing a document's doctype and element in one call works.

### Mutation algorithms do the tree surgery and nothing else, for now

The standard's insert, remove, and adopt algorithms also update live ranges and node iterators, queue mutation records, assign slots, enqueue custom element reactions, and run hooks other standards define (insertion steps, removing steps, adopting steps, children changed steps, post-connection steps). None of those exist yet, so the algorithms here are the validity checks plus the changes to the tree. The exception is the HTML `template` element's adopting and cloning steps (see "Template contents live in the DOM"). "Host-including inclusive ancestor" follows template contents' hosts; there are no shadow roots yet.

When the Document package needs to react to tree changes (a `<script>` being connected, a `<style>` changing), it reads the change log (see "A change log the owner drains"); `DOMTree` does not call back into other packages.

### Removing a node does not free it

`removeChild` and `remove` unlink a node and leave it, with its subtree, in storage, where it can be inserted again. Only `reclaim(keeping:)` frees nodes, when whoever knows which nodes are still referenced asks it to (see "How the JavaScript engine holds nodes"). Without scripts nobody needs to: a removed node stays allocated until its `DOMTree` is dropped.

### Processing instructions have no attribute map yet

The standard recently gave `ProcessingInstruction` an attribute map parsed from its data (pseudo-attributes such as `href` in `<?xml-stylesheet?>`). Not implemented: nothing in the engine reads it yet, and it can be computed from the data when something does. Processing instruction targets live in a dictionary keyed by node rather than a storage column, because the nodes are rare.

### Names are stored as strings, not interned

Chosen: element and attribute names, prefixes, and namespaces are `String`s in the element's side record.

Rejected for now: interning them as small integers ("atoms") so that comparing names is comparing integers. Swift stores strings of up to 15 bytes of UTF-8 inline, which covers every HTML, SVG, and MathML element name and nearly every attribute name, so comparing them touches no heap and no reference counts. Interning is a storage-private change that can be made later without touching the API, if selector matching shows it matters; add it to the benchmark first.

### Kind-specific reads return nil for other kinds

Chosen: `tree.localName(of:)`, `tree.data(of:)`, `tree.target(of:)` and the like return nil when the node is not of the kind that has that property, and kind-specific writes (`setAttribute`, `setData`) do nothing.

Rejected: trapping with a precondition. A browser must not crash on a confused caller, and the Bindings package dispatches on the wrapper's class, so it never asks the wrong kind in practice. Rejected: a typed handle per kind (`ElementID`, `TextID`). It multiplies the API and every traversal would have to convert back and forth.

### An HTML or XML document is a `DocumentLanguage`

The standard calls this the document's "type" ("xml" or "html"). `DocumentType` already means the doctype node, so the enum is named `DocumentLanguage`.

### Attributes are values on their element, not nodes in the tree

Chosen: an element's attributes are a list of plain values (namespace, prefix, local name, value) stored with the element (since moved into one array for the whole tree; see "Attributes in one array for the whole tree").

Rejected: an `Attr` node per attribute, as the standard's IDL has it. Attributes never participate in the tree (no parent, no children, no siblings), so making each one a row would spend 28 bytes of links on nothing, and the parser, selector matching, and style only ever want name and value. The Bindings package can give scripts `Attr` objects whose identity is (element, namespace, local name); detached `Attr` nodes (`createAttribute`, `setAttributeNode`) can be added then as a side table without changing how elements store attributes.

### `DOMTree` is a struct with value semantics

Chosen: `DOMTree` is a `Sendable` struct whose storage is a few arrays. Mutating it needs exclusive access, which the compiler checks. Copying it is cheap until one of the copies is mutated, so style or layout can be handed a snapshot to read on another thread while the original keeps changing.

Rejected: a `final class` owning the same arrays. It would need to be isolated to an actor or marked unchecked to cross threads, and would give readers no stable snapshot.

### One tree owns the nodes of many documents

Chosen: a `DOMTree` holds every document that can exchange nodes with the others (in browser terms, one per agent), and each node records its node document. Adopting a node into another document changes that record and leaves the node's `NodeID` alone.

Rejected: one arena per document. Adoption would have to copy the subtree into the other document's arena, which changes every handle and breaks the identity scripts rely on (`adoptNode` returns the same object).

### How the JavaScript engine holds nodes

The mechanism is built (`reclaim(keeping:)`, `isValid(_:)`, the generation in `NodeID`); the bindings that use it are not. The protocol they must follow:

- Reference: a wrapper object on the JavaScript heap holds a `NodeID` and reaches the `DOMTree` through its realm. The tree never holds a reference to a JavaScript object, so there is no cycle between ARC and the garbage collector.
- Identity: the bindings keep one table per tree from `NodeID` to wrapper, weak in the collector's sense, so the same node always yields the same object. `NodeID` is `Hashable` for this, and a reclaimed node's `NodeID` never equals a later node's, so a stale table entry cannot answer for a new node.
- What is reachable: from a node, script can reach every node of its tree (through `parentNode` and `childNodes`), its node document (`ownerDocument`), a `template`'s contents (`content`), and through those, their trees in turn. `reclaim(keeping:)` keeps exactly that closure, plus each kept document's inert template document and each kept template contents' host (which scripts cannot reach, but which the hierarchy checks follow).
- Marking: when the collector marks a wrapper, it must treat every wrapper whose node is in that closure as reachable too, because script can navigate to it and may have put properties on it. `root(of:)`, `nodeDocument(of:)`, `templateContents(of:)`, and `host(of:)` give the edges.
- Sweeping: after marking, the bindings call `tree.reclaim(keeping:)` with the `NodeID` of every marked wrapper and every document the embedder keeps (each document shown in a browsing context, and any it holds for other reasons). Documents are not kept for being documents. The call frees everything else and returns how many nodes it freed. Then the bindings drop the table entries of wrappers the collector finalized; every remaining entry's `NodeID` is still valid.
- Everyone else who holds `NodeID`s across a reclaim (style and layout caches, change records not yet taken) must drop them or check `isValid(_:)` before reading. Reading through a reclaimed `NodeID` stops the program. The simplest order for the owner is: take the change log, reclaim, then let the other holders drop what `isValid` rejects.
- Mutation during traversal: handles are row numbers, not pointers, and rows do not move, so a handle held across a mutation stays valid and simply reports the node's new position. Live collections (`NodeList`, `HTMLCollection`) are the bindings' to compute; they can invalidate from the change log.

### Reclaimed rows are reused, and stale `NodeID`s are caught

Chosen:

- `reclaim(keeping:)` marks the closure described above with one flag per row, then frees every unmarked row that is not already free. Freeing empties the node's side data (so strings and attribute lists are released), takes it out of the ID index and the template, host, and processing instruction tables, and puts the row on a free list. There is one free list per side array (character data, documents, fragments, doctypes, elements), so a reused row reuses its slot in that array too and nothing grows while a page churns nodes. A freed row is marked by having no node document.
- `NodeID` carries a 16-bit generation, and each row stores its current one in what was padding: the row is still 32 bytes. Freeing a row increments its generation, so every old `NodeID` of it is stale at once, not only after reuse. A row whose generation would reach 65,535 is retired instead of reused, so no generation repeats; that leaks one row per 65,535 reuses of it.
- Every read of a node a caller names checks the generation and stops the program on a mismatch, as passing a `NodeID` from another tree already did. It goes through two accessors (`row(of:)` and `checkedRow(of:)`); walks that follow stored links read rows directly, because a stored link always names a live node.
- Reuse is tested first by one counter, so building a tree that never had nodes reclaimed does not look at the free lists.

Cost, interleaved runs of `script/benchmark 1000000 public` on a loaded machine, nanoseconds per node:

| `DOMTree` through its public API | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|----------------------------------|------:|-----------:|------------:|-------------:|-------:|---------:|
| before                           |  75.2 |       12.8 |        29.5 |         15.4 |   14.9 |     21.6 |
| generation checked on reads      |  78.7 |       14.2 |        31.9 |         15.5 |   16.5 |     21.9 |
| and free lists                   |  81.7 |       14.3 |        31.9 |         14.7 |   16.4 |     21.9 |

Element creation builds its record in place: routing it through a helper that takes the record as an argument, as the other kinds do, measured about 13 nanoseconds more per node built.

Rejected:

- 32-bit generations: `NodeID` takes 8 bytes in an array either way, but the row would grow from 32 to 36 bytes.
- Checking generations only in debug builds: a stale `NodeID` in a release build would silently read whatever node took its row, which is the bug this exists to catch. The measured cost is a few percent.
- Returning nil or doing nothing for a stale `NodeID` instead of stopping: most reads are not optional, and a stale handle means the holder broke the protocol above, unlike asking an element question of a text node, which is an ordinary confusion.
- Keeping every document implicitly: a document a script made and dropped (`createHTMLDocument()`) would never be freed.
- A reclaim that takes the dead nodes instead of the live ones: only the collector knows which wrappers died, but nodes without any wrapper (most of a parsed page) would need listing too.
- Reusing any free row for any kind: the side array slot of the old kind would leak, so a page that churns text and elements would grow without bound.

### Storage: an arena of rows with 32-bit links

Chosen: every node is one fixed-size row in a single contiguous array owned by the `DOMTree`. A row holds five links (parent, first child, last child, previous sibling, next sibling) as 32-bit row numbers, the node's kind, its node document, and an index into a side array for data only some kinds have (element names and attributes, character data, doctype identifiers). A `NodeID` wraps the row number.

Measured with `script/benchmark` on an Apple M1, Swift 6.4.2, release build, 1,000,000 nodes, best of 7 rounds, nanoseconds per node:

| Candidate                                              | Bytes per node | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|--------------------------------------------------------|---------------:|------:|-----------:|------------:|-------------:|-------:|---------:|
| class graph, child arrays, weak parent                 |             56 | 114.6 |       30.4 |        31.6 |        373.9 |   33.8 |     63.4 |
| class graph, sibling links, unowned(unsafe) back links |             80 |  26.8 |       14.9 |        16.3 |         61.6 |   16.5 |     34.1 |
| arena, one array of rows, 32-bit links                 |             28 |  15.8 |        7.5 |        10.3 |         17.1 |    8.2 |      0.7 |
| arena, one array per field, 32-bit links               |             28 |  34.5 |        8.3 |        10.7 |         13.2 |    7.7 |      0.7 |

Bytes per node counts the object or row only: the child-array graph also pays for each node's array buffer, and the arenas also pay for side-array entries. A second run and a 50,000-node run gave the same ordering within a few percent.

Rejected:

- (a1) Class graph, each node owning an array of children with a weak parent. The idiomatic design and the slowest everywhere: 7 times slower to build than the row arena, 4 times slower to traverse, and 22 times slower to walk to the root, because every hop through a weak or strong reference is reference-counting traffic.
- (a2) Class graph with sibling links and `unowned(unsafe)` back links, the shape C++ engines use. It needs unchecked references to be competitive, a hand-written deinitializer so a long run of siblings does not overflow the stack when released, and is still about 2 times slower than the row arena to build and traverse and 3.6 times slower to walk to the root, at nearly 3 times the memory. Its nodes are not `Sendable`. Its one real advantage is that ARC frees unreachable nodes for free; the arena needs the sweep described above.
- (b2) Arena with one array per field. As fast as rows to traverse and a little faster to walk to the root, but 2 times slower to build (seven array appends per node instead of one), and building is what the HTML tree builder does all day.
- (c) Noncopyable node types. Considered and not benchmarked: a tree whose nodes have parent, sibling, and child links is a graph of shared references, which is exactly what unique ownership cannot express without falling back to indices or unsafe pointers.

Consequences for consumers: the tree builder gets appends that touch two rows; selector matching and style get traversal that reads one contiguous array and a tree they can read from another thread; layout gets the same; scripts get handles that survive mutation.

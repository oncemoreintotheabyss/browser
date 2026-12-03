# DOM

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The node tree of the [DOM Standard](https://dom.spec.whatwg.org/): documents, doctypes, document fragments, elements, text, comments, processing instructions, CDATA sections, and attributes; the tree mutation algorithms with their validity checks; traversal and lookup; namespaces and name validation.

Not here: events, ranges, mutation observers, shadow trees, custom elements, anything HTML-specific (that is the Document package), and anything about JavaScript bindings (that is the Bindings package). Parsing is the HTMLParser package's job; it emits tree-construction events and something else applies them to this tree.

## Contract

Exposed to other packages:

- `DOMTree`: a value that owns every node of a group of documents that can exchange nodes. All reading and mutation goes through it.
- `NodeID`: a small `Sendable`, `Hashable` handle naming one node of a `DOMTree`. It says nothing about how nodes are stored.
- `NodeKind`, `DocumentLanguage`, `Attribute`, `Namespace`, `DOMError`: plain values.

Consumed from other packages: nothing.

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

"Done" is defined by web-platform-tests, folder `dom/nodes`. Those tests are JavaScript and nothing in this repo can run them yet, so there is no ratchet to keep for this package yet. Until there is one:

- `script/bootstrap` fetches `dom/` at a pinned commit to `Suites/wpt` for reading.
- Cases are ported by hand into Swift tests. Each ported test carries a comment naming the wpt commit and the file it came from.
- When the Bindings package can run wpt against this tree, the ratchet (expected failures per upstream file) belongs there or here; decide then.

## Benchmark

`script/benchmark` builds and runs the `DOMBenchmark` executable in release mode. It is not part of `script/test`. Pass a node count to change the tree size: `script/benchmark 50000`.

It compares storage designs on a page-shaped tree: building it by appending in document order, matching by name and by class in tree order, walking from every node to the root, moving children, and tearing the tree down. Re-run it before changing the storage design, and add a candidate there before adopting it.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Cloning walks with a loop, not recursion

`clone(_:subtree:)` copies a subtree iteratively. The standard describes it recursively, but scripts can nest elements far deeper than the stack is (the test clones a chain 200,000 deep). The same goes for every other walk in this package: none recurses per level of the tree.

### `replaceChildren` takes one node, not a list

The standard's `replaceChildren(...nodes)` first converts its arguments (nodes and strings) into a single node, wrapping several in a document fragment. That conversion is a binding concern, so `replaceChildren(of:with:)` takes the already-converted node or nil. Its validity check excludes all of the parent's current children, as the standard now says, so replacing a document's doctype and element in one call works.

### Mutation algorithms do the tree surgery and nothing else, for now

The standard's insert, remove, and adopt algorithms also update live ranges and node iterators, queue mutation records, assign slots, enqueue custom element reactions, and run hooks other standards define (insertion steps, removing steps, adopting steps, children changed steps, post-connection steps). None of those exist yet, so the algorithms here are the validity checks plus the changes to the tree. "Host-including inclusive ancestor" is plain inclusive ancestor, because there are no shadow roots or template contents yet.

Expected next: when the Document package needs to react to tree changes (a `<script>` being connected, a `<style>` changing), `DOMTree` should record what changed (a small log of inserted and removed nodes that the owner drains), not call back into other packages. A callback would make `DOMTree` hold a closure, which would cost it `Sendable` and value semantics.

### Removed nodes are not freed

`removeChild` and `remove` unlink a node and leave it, with its subtree, in storage, where it can be inserted again. Nothing reclaims a node that is never inserted again until the whole `DOMTree` is dropped. See "How the JavaScript engine is expected to hold nodes" for the sweep that will.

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

Chosen: an element's attributes are a list of plain values (namespace, prefix, local name, value) stored with the element.

Rejected: an `Attr` node per attribute, as the standard's IDL has it. Attributes never participate in the tree (no parent, no children, no siblings), so making each one a row would spend 28 bytes of links on nothing, and the parser, selector matching, and style only ever want name and value. The Bindings package can give scripts `Attr` objects whose identity is (element, namespace, local name); detached `Attr` nodes (`createAttribute`, `setAttributeNode`) can be added then as a side table without changing how elements store attributes.

### `DOMTree` is a struct with value semantics

Chosen: `DOMTree` is a `Sendable` struct whose storage is a few arrays. Mutating it needs exclusive access, which the compiler checks. Copying it is cheap until one of the copies is mutated, so style or layout can be handed a snapshot to read on another thread while the original keeps changing.

Rejected: a `final class` owning the same arrays. It would need to be isolated to an actor or marked unchecked to cross threads, and would give readers no stable snapshot.

### One tree owns the nodes of many documents

Chosen: a `DOMTree` holds every document that can exchange nodes with the others (in browser terms, one per agent), and each node records its node document. Adopting a node into another document changes that record and leaves the node's `NodeID` alone.

Rejected: one arena per document. Adoption would have to copy the subtree into the other document's arena, which changes every handle and breaks the identity scripts rely on (`adoptNode` returns the same object).

### How the JavaScript engine is expected to hold nodes

Not built yet; this is the plan the storage was chosen against.

- Reference: a wrapper object on the JavaScript heap holds a `NodeID` and reaches the `DOMTree` through its realm. The tree never holds a reference to a JavaScript object, so there is no cycle between ARC and the garbage collector.
- Identity: the Bindings package keeps one table per tree from `NodeID` to wrapper, weak in the collector's sense, so the same node always yields the same object. `NodeID` is `Hashable` for this.
- Lifetime: a node's row is never moved, and never reused while anything can name it. A node is alive while its tree's root is a document the embedder keeps, or while any node in its tree has a live wrapper (every node in a tree can reach every other through `parentNode` and `childNodes`). While marking, the collector asks for the root of each marked wrapper's node and treats all wrappers in that tree as reachable. After marking, it hands `DOMTree` the set of live roots, and `DOMTree` sweeps the rest onto a free list. When that sweep is added, `NodeID` gains a generation count so a stale handle is caught instead of naming a recycled row; `NodeID` is opaque so this is not a contract change.
- Until that sweep exists, a removed node stays allocated until its `DOMTree` is dropped. That is correct, and enough for parsing and rendering pages without scripts.
- Mutation during traversal: handles are row numbers, not pointers, and rows do not move, so a handle held across a mutation stays valid and simply reports the node's new position. Live collections (`NodeList`, `HTMLCollection`) are the Bindings package's to compute; if they need caching, `DOMTree` can expose a mutation counter to invalidate against.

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

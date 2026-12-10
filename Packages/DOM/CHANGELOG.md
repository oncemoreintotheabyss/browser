# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Boundary points and their order, static ranges with the text in them, and a Selection value with an anchor, a focus, a range, and a direction.
- Added `insertAdjacentElement(_:position:relativeTo:)`, `insertAdjacentText(_:position:relativeTo:)`, and `matches(_:selector:)` and `closest(_:matching:)`, which take an `ElementSelector` the caller supplies, so DOM does not depend on Selectors; and `DOMError.syntax`.
- Added the `ParentNode` and `ChildNode` methods that take lists of nodes and strings, as `NodeOrString`: `prepend(_:to:)`, `append(_:to:)`, `replaceChildren(of:with:)`, `insert(_:before:)`, `insert(_:after:)`, and `replace(_:with:)`.
- Added `toggleAttribute(_:force:on:)`, `attributeNames(of:)`, and `hasAttributes(_:)`.
- Added the `CharacterData` offset methods, counting UTF-16 code units: `dataLength(of:)`, `substringData`, `appendData`, `insertData`, `deleteData`, and `replaceData`; `splitText(_:at:)` and `wholeText(of:)`; and `DOMError.indexSize`. Each change is recorded in the change log.
- Added `isEqualNode(_:to:)`, `isSameNode(_:as:)`, `lookupNamespaceURI(_:of:)`, `lookupPrefix(_:of:)`, and `isDefaultNamespace(_:of:)`, for nodes and for `Attr` nodes.
- Added `Attr` nodes: `AttributeNodeID`, `createAttribute`, `attributeNode(_:of:)` and its namespace and index forms, `setAttributeNode`, `removeAttributeNode`, `attributeCount(of:)`, `ownerElement(of:)`, `setValue(_:of:)`, and `DOMError.inUseAttribute`.
- script/benchmark compares two ways of storing attributes: a list per element, and one array for the whole tree. `script/benchmark <count> attributes` runs only those and `DOMTree`.
- Attributes are stored in one array for the whole tree instead of a list per element: building a tree is about 15% faster and dropping it more than twice as fast.
- Added `reclaim(keeping:)`, which frees every node not reachable from the given nodes and reuses their rows, and `isValid(_:)`. `NodeID` carries a generation, so reading through the `NodeID` of a reclaimed node stops the program instead of reading whatever replaced it.
- `element(withID:in:)` reads an index of IDs instead of walking the tree.
- Added a change log: `startRecordingChanges()`, `stopRecordingChanges()`, `isRecordingChanges`, and `takeChanges()`, which returns `DOMChange` records of insertions, removals, attribute changes, and character data changes. Off by default. `script/benchmark <count> public recording` builds with it on.
- `script/benchmark <count> public` measures `DOMTree` alone.
- Added `createProcessingInstruction(uncheckedTarget:data:in:)`, the parser's entry point, which checks nothing.
- Fixed `adopt(_:into:)` given a node that is not a document: it adopts into that node's node document, as the creation methods do.
- Every HTML `template` has template contents, a document fragment owned by an inert document, adopted with the template and copied by `clone`. Added `templateContents(of:)` and `host(of:)`. Inserting a template into its own contents throws.
- Creation methods accept any node as `in:`, meaning that node's document.
- Made the reads traversal is built from inlinable across packages; walking and matching through the public API is 2 to 3 times faster.
- Added `hasClass(_:of:ignoringASCIICase:)`, which tests one class without building the class list.
- Added `DOMTree` itself to `script/benchmark`, driven through its public API.
- Added `DocumentMode` with `mode(of:)` and `setMode(_:of:)`.
- Added lookup: `id(of:)`, `classNames(of:)`, `element(withID:in:)`, `elements(withTagName:in:)`, `elements(withLocalName:namespace:in:)`, `elements(withClassNames:in:)`.
- Added `compareDocumentPosition(of:with:)` and `DocumentPosition`.
- Added tree order traversal: `following(_:within:)`, `followingSkippingDescendants(_:within:)`, `descendants(of:)`, `ancestors(of:)`, `root(of:)`, `isConnected(_:)`, `contains(_:within:)`.
- Added `clone(_:subtree:)` and `importNode(_:into:subtree:)`.
- Added `normalize(_:)`.
- Added `textContent(of:)` and `setTextContent(_:of:)`.
- Added `replaceChild(_:with:in:)` and `replaceChildren(of:with:)`.
- Added `adopt(_:into:)`, which moves a node and its descendants to another document.
- Added `removeChild(_:from:)` and `remove(_:)`.
- Added `insert(_:into:before:)` and `append(_:to:)` with the standard's pre-insert validity checks, including document fragments and adoption across documents.
- Added reading the tree: `parent(of:)`, `firstChild(of:)`, `lastChild(of:)`, `previousSibling(of:)`, `nextSibling(of:)`, `children(of:)`, `hasChildren(_:)`.
- Added element attributes: `Attribute`, and getting, setting, and removing by qualified name or by namespace and local name.
- Added `DOMTree`, `NodeID`, and `NodeKind`, with creation of documents, doctypes, document fragments, elements, text, comments, CDATA sections, and processing instructions, including the standard's name validation and namespace checks.
- Chose the storage design for the node tree, an arena of rows with 32-bit links, and recorded it with benchmark numbers in `AGENT.md`.
- Added `script/benchmark`, which compares candidate storage designs for the node tree.
- Fetch web-platform-tests `dom/` in `script/bootstrap`, for porting test cases by hand.
- Generated the DOM package.

# Template contents live in the DOM

Chosen: every element created in the HTML namespace with local name `template`, by any path (`createElement` in all its forms, `clone`, `importNode`, the parser), gets its template contents at creation: a document fragment whose host is the template and whose node document is the template's node document's appropriate template contents owner document (HTML, "The `template` element").
The tree algorithms run the template's steps: adoption adopts the contents into the new document's owner document, cloning with `subtree` copies the contents' children, and the pre-insert and replace checks use "host-including inclusive ancestor", so a template cannot go into its own contents.
`templateContents(of:)` and `host(of:)` read them.

- Storage: two dictionaries keyed by row (template to contents, contents to host), like processing instruction targets: templates are rare, so they do not earn a column.
  A template's row also carries a flag, `hasTemplateContents`, which fits in the row's padding (the row is still 32 bytes), so adoption, cloning, and the hierarchy check test a bit instead of hashing.
  The inert document is recorded on the document's record.
- Cost: element creation checks for a template by counting the local name's UTF-8 bytes before comparing it with `template`.
  Comparing the strings first, or copying the record out to compare, added 5 to 25 nanoseconds to every element built; with the count first, building measured 71 to 77 nanoseconds per node against 70 to 77 before (interleaved runs on a loaded machine, `script/benchmark 1000000 public`).
- The inert template document is made the first time a document needs one, for every document.
  The standard makes one per document "not created by this algorithm", whether or not it has a browsing context; the test that template contents' owner differs from the template's document holds for documents without one too.
  It has the same language as its document, and the default content type for that language (`text/html` for HTML).
- A copy of a document does not share its inert template document; it gets its own when it needs one.
- Cloning and adoption reach nested template contents through a work list, not recursion, for the same reason the tree walks do not recurse.
- "Host-including inclusive ancestor" only walks up through hosts when the node being inserted has children or template contents; a fresh leaf, which is what a parser inserts, costs what it did.

Rejected: leaving template contents to the Document package or to `DocumentParser`'s side table.
Their existence changes adoption, cloning, and the hierarchy checks, which are this package's algorithms, and a side table outside would not be told when `clone` or `adopt` runs.

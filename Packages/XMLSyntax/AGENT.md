# XMLSyntax

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

XMLSyntax turns the bytes of an XML document into tree-construction events, as HTMLParser does for HTML.
It parses XML 1.0 (Fifth Edition) and Namespaces in XML 1.0, strictly: the first well-formedness or namespace error is fatal and reports its position.
It reads the internal DTD subset for entities and attribute defaults, but never validates and never fetches anything.
Every resource it spends on hostile input is bounded by a limit in `XMLLimits`, each recorded as a decision.
It does not build a DOM, run scripts, or decide what a document becomes after an error: DocumentParser does, following the HTML Standard's XML parser section.

## Contract

`XMLLimits` holds the hard limits, with the decided numbers as its defaults.
`XMLReader` reads a whole document's text into `XMLToken`s and throws an `XMLSyntaxError` (an `XMLSyntaxErrorCode` and an `XMLSourcePosition`: line, UTF-16 column, UTF-8 offset) at the first well-formedness error or limit passed, then hands out nothing more.
It checks what spans tokens: one root element, matching end tags, nesting depth, and nothing but comments, processing instructions, and white space around the root.
`XMLTokenizer` checks each token's own grammar: characters, names, references, comments, processing instructions, CDATA sections, the XML declaration, and attribute-value normalization for undeclared attributes.
`XMLReader` also processes namespaces: it resolves each `XMLStartTag`'s and `XMLAttribute`'s `namespace` and rejects what Namespaces in XML 1.0 forbids; `XMLQualifiedName` splits a name into prefix and local name.
A namespace error's position is its start tag's.
A document type declaration comes out as an `XMLDocumentType` (name and identifiers); its internal subset is read and every markup declaration in it checked, and the external subset is never loaded.
Internal parameter entities between declarations are expanded, under the entity nesting and expansion limits; after a reference to an external or undeclared one, entity declarations are no longer processed, as XML 1.0 section 5.1 says for processors that read no external markup.
Entity and attribute declarations are kept in an `XMLDocumentTypeDefinition`; content models are checked, not kept.
A start tag gets the declared defaults of the attributes it leaves out, and values of attributes declared other than `CDATA` have their spaces collapsed, before namespaces are processed, so a defaulted `xmlns` counts.
Internal general entities are expanded: in content, the tokenizer reads the replacement text through an `XMLEntityFrame` as if it stood in the document, and checks that its elements nest within it; in attribute values, it appends the replacement text normalized.
Errors inside replacement text are reported at the outermost reference in the document.
Every expansion counts against the entity expansion, nesting, and amplification limits, and recursion is fatal.
References to entities never read add nothing (see the decision).
A document whose public identifier is one of the XHTML or MathML ones gets the HTML Standard's named character references from the `XMLNamedCharacterReferences` its consumer passes in; XMLSyntax keeps the list of identifiers, not the table.
The package has two products.
`XMLSyntax` reads text and depends on nothing; `XMLDecoding` turns bytes into text through TextEncoding.
They are apart because TextEncoding's own tests use DocumentParser, which depends on XMLSyntax: if XMLSyntax linked TextEncoding, those tests would link it twice.
`XMLDocumentDecoder(bytes:transportEncoding:)` finds the encoding from the byte order mark, UTF-16's `<?` without one, and the XML declaration's `encoding`, which `XMLDeclarationPrefix` reads as ASCII before decoding, and decodes through TextEncoding in its fatal mode.
A `transportEncoding` (a response's `charset`) comes after the byte order mark and before the declaration, which is then not consulted, as RFC 7303 says; `encoding()` says what is used, and `decoded` is the text or the error.
`XMLReader(decoded:)` and `XMLTreeBuilder(decoded:)` take that result: a decoding error is the first thing they throw; illegal bytes are reported where they start in the text.
`XMLTreeBuilder` turns the reader's tokens into `XMLTreeEvent`s, in the shape of HTMLParser's: `nextEvent()` hands out one at a time, elements are named by `XMLNodeID`s in increasing order (`XMLNodeID.document` is the document), and `XMLElementDescription` and `XMLTreeAttribute` carry names split into namespace, prefix, and local name as the DOM keeps them.
Nodes are only ever appended to a parent, so an insertion point is a parent id.
Text read in pieces is merged into one `insertText`, white space outside the root element makes no event, and CDATA sections come out as their own nodes.
An HTML or SVG `script` gets `runScript` right after its `closeElement`, as the HTML Standard's XML parser section runs scripts.
The text read before an error is handed out before the error is thrown.
Input in chunks is not built (#2864); both parsers take whole documents.
DocumentParser is the consumer (#2597, #2667).

## Conformance

The W3C XML Conformance Test Suite defines done.
`script/bootstrap` fetches its pinned tarball into `Suites/xmlconf`.
The `xmlconf` rows, in the XML area, count every test in every catalog the suite lists.
A `not-wf` test passes when it is rejected, and a `valid` one when it is accepted.
XML 1.1, Namespaces 1.1, validity, `NAMESPACE="no"`, and editions-one-to-four tests are skipped as not supported, citing their decisions, and `error` tests as having nothing to check.
Each test document is read as bytes, so its encoding is detected as a page's would be.
A `not-wf` test that refers to external entities and is accepted is skipped as not supported, since its error may be in an entity that is never read.
The numbers are on [the conformance site](https://oncemoreintotheabyss.github.io/spec/).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

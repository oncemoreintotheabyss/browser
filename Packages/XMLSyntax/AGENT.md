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
The parser and its events come next (#2591 onward); DocumentParser is their consumer (#2667).

## Conformance

The W3C XML Conformance Test Suite defines done.
`script/bootstrap` fetches its pinned tarball into `Suites/xmlconf`.
The `xmlconf` rows, in the XML area, count every test in every catalog the suite lists.
Until the parser runs, every test is a skip: XML 1.1, Namespaces 1.1, and validity tests as not supported, the rest as not run yet.
The numbers are on [the conformance site](https://oncemoreintotheabyss.github.io/spec/).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

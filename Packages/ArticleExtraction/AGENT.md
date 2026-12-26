# ArticleExtraction

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Before you start

This is an independent implementation, released under CC0 as the rest of the repo is.
Mozilla's Readability.js solves the same problem under the Apache License, and a port of it would carry that license, so:

- Do not open the source of Readability.js, or of any port or fork of it, in any language.
  Its test pages are the only thing used from that project, and `script/bootstrap` fetches nothing else.
  If you have read the source in this session, leave this package to someone else.
- Do not write rules, word lists, or numbers from memory of it.
  Each comes from the HTML Standard, ARIA, schema.org, Open Graph, or from looking at pages, and a comment or a decision says which.
- Call it an independent implementation, not a clean room one.
  An AI model may have seen the original in training, and we cannot show otherwise.

## Scope

A page's HTML and URL go in, and its article comes out, or nil when it has none.
Reader mode and Archive use it.
It works from the HTML alone, runs no JavaScript, and loads nothing, so it is the same for every engine.

How an article looks is not here, and neither is turning one into Markdown.

## How it works

`Article(extractedFrom:url:)` parses the page into a `Page`, reads its `PageMetadata`, takes out what the page hides and its clutter, and gives the rest to `ArticleFinder`, which returns the parts to keep.
Then the byline and the repeated title leave those parts, and `Page.cleanUp` gives pictures their real addresses, makes every address absolute, and leaves only markup that says something.
`RunningText` is the one place that measures text.

## Contract

- `Article`: `title`, `byline`, `siteName`, `publishedTime`, `excerpt`, `language`, `direction`, and `content`, which is HTML.
  Everything but `content` and `excerpt` is nil when the page does not state it, and is given as the page states it: `publishedTime` is text, not a date.
- `Article(extractedFrom:url:)`: the article of a page, or nil.

It uses `DocumentParser` to parse with scripting off, `DOM`, `HTMLElements`, `Infra` for JSON, and `WebURL`.

## Conformance

Mozilla's test pages, `test/test-pages` of [mozilla/readability](https://github.com/mozilla/readability), checked twice by `ArticleExtractionConformanceTests`:

- Whole, with each page's metadata: the row `mozilla readability` on [the conformance site](https://oncemoreintotheabyss.github.io/spec/html/).
  Content passes when both trees have the same elements, attributes, and text.
  That also asks for Mozilla's own way of writing the markup, so a good article can fail it: do not chase it by guessing how their code works.
- By the article's words alone, in order: not reported, with its lists in `Tests/ExpectedFailures/Words/`.
  Steer by this one.

`CONFORMANCE_VERBOSE=1` shows where each failing page first differs.

The pages are a measure, not a specification.
Do not fit rules to them: try other pages too, and prefer keeping too much to losing a paragraph.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

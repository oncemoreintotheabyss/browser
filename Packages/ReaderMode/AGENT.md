# ReaderMode

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Reader mode's page: a page's HTML, its address, and a font in, and a finished HTML document with only its article out.
Everything about how an article looks is here.

Not here: finding the article (ArticleExtraction), showing the document (an engine, through `EngineInterface`), and when Reader mode is on (BrowserUI).

## Contract

Exposed:

- `ReaderPage.html(forArticleIn:from:font:locale:timeZone:)`: `async`, off the main actor; `nil` when the page has no article.
- `ReaderFont`: `serif` or `sansSerif`.

Consumed: `Article` from ArticleExtraction, `DocumentTree` from DocumentParser, `DOMTree` from DOM, `WebURL`.

## Conformance

No upstream suite.
The tests make articles of the pages in `Tests/Fixtures/`.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

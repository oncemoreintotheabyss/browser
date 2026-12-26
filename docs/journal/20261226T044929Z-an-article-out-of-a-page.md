# An article out of a page

The new package ArticleExtraction takes a page's HTML and gives back its article: clean HTML, with the title, byline, date, and excerpt, or nothing when the page has no article.
Reader mode and Archive will both use it.
It runs no JavaScript and works from the HTML alone, so it does not matter which engine shows the page.

It is an independent implementation.
Mozilla's Readability.js solves the same problem under another license, so nobody working on this opened its source; its 130 test pages are used only as a measure.
Our rules come from the standards and from looking at pages, and each number's source is written down in the package's `decisions/`.

When a rule is in doubt it keeps, because a leftover link is a smaller fault than a missing paragraph.
That is also why some test pages stay on the failing list: we keep captions and photo credits that Mozilla drops.

The work found a crash that any page could have caused: two calls to `removeAttribute()` in the right order made the DOM read past the end of its attribute array (#3238).

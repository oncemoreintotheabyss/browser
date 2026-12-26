# Which metadata wins

A page often states a title, an author, or a date in several places that do not agree.
For each part, the first of these that has text is taken:

| Part | Sources, first to last |
| --- | --- |
| Byline | JSON-LD `author`, Dublin Core `creator`, `author`, `parsely-author`, `article:author` |
| Excerpt | JSON-LD `description`, Dublin Core `description`, `og:description`, `description`, `twitter:description` |
| Published time | JSON-LD `datePublished`, `article:published_time`, `parsely-pub-date` |
| Site name | JSON-LD `publisher`, `og:site_name` |
| Title | JSON-LD `headline`, Dublin Core `title`, `og:title`, `twitter:title`, `parsely-title`, the `title` element |

The order comes from reading what Mozilla's test pages state beside what is expected of them.
JSON-LD describes the article itself, while Open Graph and Twitter's cards are often a line to catch the eye on another site.

JSON-LD counts only when its context is schema.org and its type is `Article` or one under it, as [schema.org](https://schema.org/Article) lists them (read December 2026).

## The less obvious parts

- An author given as plain text in JSON-LD is left out: schema.org allows a person or an organization there, and the text is as often an account's name.
- Every author is named, not only the last, as the test page `ietf-1` expects: dropping an author is worse than failing a test.
- `author` is read from `property` as well as from `name`, against the test page `buzzfeed-1`: the page names its author there, and correctly.
- `article:author` is left out when it is an address, as Open Graph says it should be, since that names nobody.
- Twitter's `creator` and `site` are account names, and are not read.
- Text that the page escaped twice is decoded once more.
  The test page `msn` expects its `&nbsp;` to stay.
- Language and direction are the nearest `lang` and `dir` at or above the article, as HTML defines them.
  The test page `rtl-4` expects no direction although its article states one.

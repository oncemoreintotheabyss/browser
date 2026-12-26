# Times stay as the page writes them

`Article.publishedTime` is the page's own text, not a `Date`.
Pages write ISO 8601 with and without a time zone, with a space for the `T`, and only a day; a `Date` would invent the missing time zone or drop the text.
Whoever shows it can read it as a date and fall back to the text.

A date is taken only from metadata that says it is the time of publishing.
A `time` element in the page may belong to a comment or to another story.

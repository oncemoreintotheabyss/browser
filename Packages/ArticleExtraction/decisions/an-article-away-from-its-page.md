# An article away from its page

## Addresses

Every address in `content` is absolute, against the page's `<base>`, so that it works in Reader mode and in an archive.

- A link into the page itself stays `#…`, as the page writes it, because its target is in the article too.
  With a `<base>` that names another page, a `#…` link leads there, as in a browser.
- A `javascript:` link becomes its content.
- An address that does not parse stays as it is.

## The excerpt

When the metadata has none, it is the first paragraph with a sentence in it: forty characters outside links, or the end of a sentence.
A paragraph in a table, a figure, or a note (`role="note"`, as Wikipedia marks "For other uses, see…") does not count.
Mozilla's test pages expect the very first paragraph instead, such as `Contents`, `When`, or a map's coordinates, and ours is kept there.

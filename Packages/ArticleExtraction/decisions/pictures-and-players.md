# Pictures and players

## Pictures that wait for a script

Many pages leave a picture's address where a script finds it when the reader scrolls.
An article is read without that script, so it gets the real address.
HTML has no name for this place, so the names come from the pages looked at:

- `data-src`, `data-lazy-src`, `data-original`, and `datasrc` are believed even when `src` has a picture, as that one is often blank or blurred.
- Any other `data-` attribute is believed only when `src` is missing or a placeholder, and only if its value ends as a picture file does.
  Pages also keep sizes, captions, and addresses for a zoomed view there.
- A `data-…srcset` becomes the `srcset`, and its largest picture the `src` when there is no other.
- A picture in a `noscript` replaces the waiting one beside it, and copies with the same file name.

A placeholder is a `data:` address under 250 characters: a transparent pixel or an empty drawing is shorter, and a picture longer.

`SourceSet` reads `srcset` here because no package does yet.
It goes when HTMLElements has a parser (#2689).

## Pictures left out

- One without an address.
- One that says it is 0 or 1 pixel high or wide: it counts visitors.
- A drawing of 32 pixels or less: the icons on the pages looked at are 6 to 29, and the smallest drawing that belongs to an article is 50.
  Without the page's style, some would be as wide as the article.
- A drawing that only refers to another one elsewhere in the page.

## Players

An embedded page stays when it is on one of the video sites in `Page+Players`; `ReaderMode` makes a link of it.
Other embeds go, since most are advertisements, counters, or boxes that need their site's script.
Rejected: keeping every embed with a size, because advertisements have one too.
A post embedded from a social site is lost this way, unless the page also has its text in a `blockquote`.

# Images are read from local files, before layout, numbered in tree order

`--html` loads every `img` before laying out, synchronously, since the tool draws one picture and has nothing to show in between.
`src` is resolved with `WebURL` against the file's own URL, and only `file` URLs are read: the tool does not touch the network, so a sample's picture cannot depend on it.
Each distinct URL is decoded once and numbered from 1 in tree order, `img` and `object` elements together, so the same page always gives the same display list.
An `object`'s file counts as an image when its bytes decode as one, whatever its extension: a local file has no `Content-Type`, and its `type` attribute is not read.
Rejected: a `--image` flag for styled-tree inputs (a styled tree names images by number only); load the HTML for that.

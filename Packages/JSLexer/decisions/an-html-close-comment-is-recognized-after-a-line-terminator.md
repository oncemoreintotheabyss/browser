# An HTML close comment (`-->`) is recognized after a line terminator in the same run of white space and comments, or before the first token of the source

That is the current specification (`InputElementHashbangOrRegExp` includes `HTMLCloseComment`), and test262 tests it.
HTML-like comments exist only when `sourceType` is `script`.

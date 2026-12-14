# Origins are user agent, user, and author; there is no presentational hint origin

The HTML rules the standard gives "as presentational hints" (`pre[wrap]`, `center`, `div[align]`, `br[clear]`) are in the user-agent stylesheet.
Their precedence differs slightly from a separate author-level hint origin (an author rule of any specificity beats them either way).
Attribute mappings that need parsing rules (`bgcolor`, `width`, `<font size>`) are not implemented.

# The parser type is `CSSSyntaxParser`

A type named `CSSParser` would have the module's name, which makes qualified names ambiguous.
Its entry points are mutating methods rather than free functions so that the parse errors stay available on the value afterwards.

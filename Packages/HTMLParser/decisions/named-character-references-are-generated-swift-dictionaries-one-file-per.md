# Named character references are generated Swift dictionaries, one file per first letter

`script/generate-named-character-references` writes them from the specification's `entities.json`.
They are merged into one dictionary on first use, and a reference is matched by trying the longest candidate first.
Rejected: one 2,231-line file (over the file length lint, and a merge hot spot), a JSON resource (a bundle lookup and a parse at startup), and a trie (more code; worth it only if profiling says so).

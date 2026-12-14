# URLPattern moved to its own package

(issue 1351), so it can run its regular expressions in JSRegExp (issue 1276) without every consumer of WebURL building a regular expression engine.
What it needs from the parser is public here: `URLComponentCanonicalizer` (the state overrides on a dummy URL, which must see the parser fail, as the public setters by design do not) and `SpecialScheme`.
Rejected: making `URLParser` and its states public, a far larger contract for one consumer.

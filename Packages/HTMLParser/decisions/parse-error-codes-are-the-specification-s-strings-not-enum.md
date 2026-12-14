# Parse error codes are the specification's strings, not enum cases

`HTMLParseErrorCode` wraps a string and is written as a literal: `report("eof-in-tag")` reads like the specification's "this is an eof-in-tag parse error".
Rejected: an enum with one case per code, because ten of the specification's names are longer than the repo's 40-character identifier limit, and abbreviating them breaks the no-abbreviations rule.
Literals are checked against the full list of codes in debug builds.

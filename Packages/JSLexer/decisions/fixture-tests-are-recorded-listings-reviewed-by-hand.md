# Fixture tests are recorded listings, reviewed by hand

The root rule is fixture files rather than inline content, and a lexer needs hundreds of small cases.
Each is a source file plus a text listing of its tokens.
Rejected: expectations written as Swift literals (long, and against the fixture rule); one big file of cases in an invented format (needs its own parser).

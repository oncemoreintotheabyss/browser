# An engine's symbol is an SF Symbol name, and every engine answers

`Engine.symbolName` is nil for an engine with no symbol, and the app shows its name instead (#2902).
Rejected: a view or an image from the engine, which would let each engine set its own size and color in the app's tabs; and a default of nil in a protocol extension, which would let an engine leave the question unanswered without noticing.

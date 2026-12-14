# Errata lists are JSON, not text

An erratum carries prose (what upstream expects, what is correct, the evidence), a link, and a correction in the suite's own shape; a text line holds none of that.
The correction is kept as a `JSONValue` and decoded by the adapter, so the engine stays format-blind.

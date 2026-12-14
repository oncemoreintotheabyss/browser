# A language range of `:lang()` serializes as an identifier when it can be written as one without escapes, and otherwise as a string

The CSSOM says "as a string"; wpt and browsers write `:lang(en)`.
The ranges are kept as plain strings, so `:lang("en")` also serializes as `:lang(en)`.
Rejected: remembering whether each range was quoted, a second type for a distinction nothing uses.

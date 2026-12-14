# Front matter is read by a small YAML parser written for the subset test262 uses

(block mappings, block and flow sequences, flow mappings, block scalars, multi-line plain scalars).
Rejected: scanning for `flags:` and `negative:` line by line, as JSLexer does (it cannot tell a key from the same text inside a description); a third-party YAML library (no third-party dependencies).

# Positions are UTF-8 offsets, a 1-based line, and a 0-based UTF-8 column

The lexer scans UTF-8 bytes, so these cost nothing.
Rejected: UTF-16 columns (what `Error.prototype.stack` consumers expect) computed per token; whoever needs them can derive them from the offset and the source.

# The dump is indented text, written by reflection

`JSSyntaxTreeDumper` reads each case's payload with `Mirror`, so a new node kind needs no dump code and the dump cannot disagree with the enum.
Rejected: ESTree JSON (no tool here consumes it, and it needs a serializer per node kind); a hand-written `switch` (eighty cases that would be split across functions to fit the lint limits).

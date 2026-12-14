# Parser identifiers map to nodes through an array

`HTMLNodeID`s are handed out densely and in increasing order, so the map is an array indexed by the raw value (index 0 is the document or fragment root).
Rejected: a dictionary, which hashes on every event.

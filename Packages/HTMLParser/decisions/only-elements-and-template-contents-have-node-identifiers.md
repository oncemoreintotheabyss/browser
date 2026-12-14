# Only elements and template contents have node identifiers

Comments, document types, processing instructions, and text are each one `insert...` event, because the builder never refers to them again.
The proposal had a create event and an insert event for every node.
Rejected: that, which doubles the events for nothing.

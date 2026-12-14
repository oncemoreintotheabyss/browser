# The map of IDs holds the handler

The standard keeps the handler, timeout, and repeat flag in the task's closure and only a unique handle in the map; here the map entry has all of them, so clearing can release the handler and an interval can reschedule itself without the loop holding the handler twice.
IDs count up from 1 per window and wrap past `Int32.max`, skipping IDs in use.

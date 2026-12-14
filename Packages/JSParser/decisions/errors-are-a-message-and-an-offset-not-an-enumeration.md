# Errors are a message and an offset, not an enumeration

Every syntax error is one `SyntaxError` to a script, and only people read the message.
Rejected: a `Kind` enum with a case per rule (about a hundred cases that nothing would switch over).

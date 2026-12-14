# The prescan stops after 1024 bytes

, the standard's encouragement, which is also where conforming documents must declare their encoding.
Running out of those bytes is "running out of bytes": the prescan aborts and "get an XML encoding" runs, reading the declaration to its `>` however far that is, as browsers do (issue 980; `kilobyte-plus-one-*.htm` end theirs at byte 1025).
Rejected: the same 1024 bytes, the standard's literal reading.
Another exception, from WebKit and Blink: a `meta` tag that starts in the first 1024 bytes is read to its end (`after-head-in-1kb.html` puts its `<` at byte 1023).
A `meta` later in the document may still be honored by the reparse.
